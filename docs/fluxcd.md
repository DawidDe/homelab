# FluxCD & Kubernetes

The [`fluxcd/`](../fluxcd) directory manages the production Talos Kubernetes cluster using FluxCD.

## Reconciliation Hierarchy

```mermaid
flowchart LR
    Repo["GitRepository: flux-system (main)"] --> InfraCtrl["infrastructure-controllers (wait: true)"]
    InfraCtrl --> InfraCfg["infrastructure-configs"]
    InfraCfg --> Apps["apps"]
```

All three `Kustomization` objects in [`fluxcd/clusters/production/`](../fluxcd/clusters/production) reconcile every `30m` with `retryInterval: 2m` and `prune: true`.

## Infrastructure Layer

### Controllers ([`fluxcd/infrastructure/controllers/`](../fluxcd/infrastructure/controllers))

| Release | Namespace | Source / Chart | Version | Notes |
| --- | --- | --- | --- | --- |
| `external-secrets-operator` | `external-secrets-operator` | `oci://ghcr.io/external-secrets/charts/external-secrets` | `3.0.0` (digest-pinned) | Syncs secrets from OpenBao |
| `csi-driver-smb` | `kube-system` | `https://raw.githubusercontent.com/kubernetes-csi/csi-driver-smb/master/charts` | `1.20.x` | Mounts Samba shares from `thor` |
| `longhorn` | `longhorn-system` | `https://charts.longhorn.io` | `1.13.x` | Default replica count `1`; backup target `cifs://192.168.178.3/backups`; privileged PSA labels |
| `cloudnative-pg` | `cloudnative-pg` | `oci://ghcr.io/cloudnative-pg/charts/cloudnative-pg` | `0.30.0` (digest-pinned) | PostgreSQL operator |

### Configs ([`fluxcd/infrastructure/configs/`](../fluxcd/infrastructure/configs))

- **[`secret-store.yaml`](../fluxcd/infrastructure/configs/secret-store.yaml)**: `ClusterSecretStore` named `vault-secret-store` pointing to `https://openbao.dawidde.de` (Vault KV v2 API), authenticating via Secret `external-secrets-operator/vault-token`.
- **[`longhorn-secrets.yaml`](../fluxcd/infrastructure/configs/longhorn-secrets.yaml)**: `ExternalSecret` pulling `CIFS_USERNAME` / `CIFS_PASSWORD` from `kv/kubernetes/longhorn`.
- **[`backup-job.yaml`](../fluxcd/infrastructure/configs/backup-job.yaml)**: Longhorn `RecurringJob`s in the `default` group:
  - `hourly-diff-backup`: `0 * * * *`, retained `168h` (7 days).
  - `weekly-full-backup`: `0 21 * * 0`, retained `336h` (14 days).

## Applications ([`fluxcd/apps/`](../fluxcd/apps))

Controlled by [`fluxcd/apps/kustomization.yaml`](../fluxcd/apps/kustomization.yaml):

| App | Active | Chart Source | Version | Storage / DB | External Secrets |
| --- | --- | --- | --- | --- | --- |
| `newt` | Yes | `oci://ghcr.io/fosrl/helm-charts/newt` | `1.8.0` | `emptyDir` | `kv/kubernetes/newt` |
| `jellyfin` | Yes | `https://jellyfin.github.io/jellyfin-helm` | `3.7.x` | Longhorn 5Gi config + SMB RO `//192.168.178.3/media` (1Ti) | — |
| `immich` | Yes | `oci://ghcr.io/immich-app/immich-charts/immich` | `0.14.0` | CNPG PG 18.6 (`vchord` + `earthdistance`, 10Gi) + Valkey (Longhorn 1Gi) + SMB `//192.168.178.3/immich` (1Ti) | `kv/global`, `kv/kubernetes/immich` |
| `fluxer` | Yes | `oci://ghcr.io/fluxerapp/charts/fluxer` | `2026.1223.200053` | Longhorn 20Gi | — |
| `alloy` | Yes | `oci://ghcr.io/grafana/helm-charts/alloy` | `1.17.0` | Stateless (clustered) | `kv/kubernetes/alloy` (mTLS cert/key) |
| `karakeep` | Yes | `https://karakeep-app.github.io/helm-charts` | `0.36.x` | Chart defaults | `kv/global`, `kv/kubernetes/karakeep` |
| `nextcloud` | Yes | `oci://ghcr.io/nextcloud/helm/nextcloud` | `9.4.7` | CNPG PG (Longhorn 10Gi) + S3 object store + Redis + Collabora + Longhorn PVC | `kv/global`, `kv/kubernetes/nextcloud` |
| `meilisearch` | No | `https://meilisearch.github.io/meilisearch-kubernetes` | `0.42.x` | Longhorn | `kv/kubernetes/meilisearch` |
| `monitoring` | No | `oci://ghcr.io/grafana/helm-charts/k8s-monitoring` | `4.6.4` | Stateless (clustered) | `kv/global`, `kv/kubernetes/monitoring` |

> `meilisearch` and `monitoring` manifests exist in `fluxcd/apps/`, but neither is currently listed in [`fluxcd/apps/kustomization.yaml`](../fluxcd/apps/kustomization.yaml) (active telemetry uses `alloy` directly).

### Notable App Details

- **Immich**:
  - Password login disabled; OAuth auto-launch configured via Pocket ID and SMTP via `smtp.eu.mailgun.org:465`.
  - Runs CloudNativePG PostgreSQL `18.6-standard-trixie` with `vchord` (`ghcr.io/tensorchord/vchord-scratch:pg18-v1.1.1`) and `earthdistance` extensions.
  - Metrics enabled (`immich.metrics.enabled = true`).
- **Alloy ([`fluxcd/apps/alloy/config.yaml`](../fluxcd/apps/alloy/config.yaml))**:
  - Scrapes `kubelet`, `cadvisor`, `kube-state-metrics`, `prometheus-node-exporter`, and annotated pods/services every `60s`.
  - Tails Kubernetes pod logs (excluding `Succeeded|Failed|Completed`).
  - Pushes with `cluster = "home-k8s"` and mTLS client certificate (`alloy-secrets`) to `https://prometheus.dawidde.de/api/v1/write` and `https://loki.dawidde.de/loki/api/v1/push`.
- **Newt**:
  - Connects the cluster to Pangolin (`Thor` site) with `mtu: 1280`.
  - Uses a Kustomize `postRenderer` in [`fluxcd/apps/newt/release.yaml`](../fluxcd/apps/newt/release.yaml) to patch the `helm.sh/chart` label to `newt-1.6.0_94756878f44a`.
- **Karakeep**:
  - Password auth disabled; OAuth auto-redirect via Pocket ID and SMTP via `smtp.eu.mailgun.org:465`.
- **Nextcloud**:
  - Uses external CNPG database `nextcloud-database-rw.nextcloud.svc.cluster.local:5432`, S3 primary object storage (`bucket: nextcloud`), Redis, Collabora (`collabora.<baseDomain>`), and CronJob enabled.

## Known Caveats in Manifests

- **[`nextcloud/cluster.yaml`](../fluxcd/apps/nextcloud/cluster.yaml)**: `backup.barmanObjectStore.endpointURL` is currently set to the placeholder `https://s3.test.com`, and `s3Credentials` swaps `name` and `key` (`key: nextcloud-backup-s3-secrets`, `name: accessId` / `accessSecret`). `nextcloud-backup-s3-secrets` also has no `ExternalSecret` yet.
- **[`jellyfin/values.yaml`](../fluxcd/apps/jellyfin/values.yaml) vs. [`pvs.yaml`](../fluxcd/apps/jellyfin/pvs.yaml)**: `jellyfin-media` PV/PVC declare `ReadWriteMany` (guest read-only SMB), while `values.yaml` sets `accessMode: ReadWriteOnce` with `existingClaim: "jellyfin-media"`.
- **[`immich/values.yaml`](../fluxcd/apps/immich/values.yaml)**: Overrides `controllers.main.containers.main.image.tag` to `v4.0.0` explicitly alongside the chart pin.
- **Pangolin routes**: `karakeep` and `collabora` (referenced by Nextcloud) do not have Terraform routes under `terraform/pangolin/resources/`.
