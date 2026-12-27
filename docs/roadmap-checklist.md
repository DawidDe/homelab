# Homelab Hardening & Backup Checklist

Tailored to your current setup: **Talos v1.14.8 / Kubernetes v1.37.4** (2 nodes: `talos-ecy-ekg`, `talos-kzt-27u`, currently **Flannel + `kube-proxy`**), **Omni**, **FluxCD** (`OCIRepository` + `HelmRelease`), **OpenBao + External Secrets Operator**, and **CloudNativePG 1.31.0** (`immich-database`, `nextcloud-database`).

> [!TIP]
> Recommended order: **1 → 2 → 3 → 4 → 5**.
> Getting backups working (Phase 2) before touching the CNI (Phase 3) keeps your data safe before any network maintenance window.

---

## Phase 1: Declarative Cluster Management with Omni (`omnictl`)

Goal: Capture your current Omni cluster state in Git so changes are diffed and applied via `omnictl cluster template sync`.

- [ ] Install/verify `omnictl` in your NixOS packages (next to `talosctl` and `cilium-cli` in [`nixos/hosts/odin/packages.nix`](../nixos/hosts/odin/packages.nix)) and authenticate against your Omni instance.
- [ ] Export your existing cluster into a YAML template:
  ```bash
  omnictl cluster template export -c <cluster-name> -o omni/cluster-template.yaml
  ```
- [ ] Commit the exported template (double-check it contains no sensitive tokens/keys before committing).
- [ ] Split out Talos config patches (e.g., `omni/patches/`) and confirm a dry-run diff shows no unexpected drift:
  ```bash
  omnictl cluster template validate -f omni/cluster-template.yaml
  omnictl cluster template diff -f omni/cluster-template.yaml
  ```
- [ ] Verify you know your recovery flow (Omni etcd backup enabled, `talosctl` access working).

**Resources:**
- [Omni: Create & Manage a Cluster (Templates)](https://docs.siderolabs.com/omni/getting-started/create-a-cluster)
- [Omni CLI Reference (`omnictl`)](https://docs.siderolabs.com/omni/reference/cli)
- [Omni Overview](https://docs.siderolabs.com/omni/overview/what-is-omni)
- [Talos v1.14 Overview](https://docs.siderolabs.com/talos/v1.14/overview/what-is-talos)

---

## Phase 2: `cert-manager` + `plugin-barman-cloud` S3 Backups

Goal: Automated internal mTLS cert management and working physical S3 backups + WAL archiving for **every** CNPG database (`immich`, `nextcloud`).

- [ ] Add `cert-manager` under `fluxcd/infrastructure/controllers/cert-manager.yaml` using your existing `OCIRepository` + `HelmRelease` pattern (`oci://quay.io/jetstack/charts/cert-manager`, `crds.enabled: true`) and register it in [`fluxcd/infrastructure/controllers/kustomization.yaml`](../fluxcd/infrastructure/controllers/kustomization.yaml).
- [ ] Wait for `cert-manager` pods and webhook to be `Ready` in the `cert-manager` namespace.
- [ ] Add `plugin-barman-cloud` under `fluxcd/infrastructure/controllers/plugin-barman-cloud.yaml` deployed into the **`cloudnative-pg`** namespace (same namespace as your CNPG operator in [`fluxcd/infrastructure/controllers/cloudnative-pg.yaml`](../fluxcd/infrastructure/controllers/cloudnative-pg.yaml)).
- [ ] Verify `Certificate` resources (`barman-cloud-server`, `barman-cloud-client`) are `Ready` and the `barman-cloud` deployment is running in `cloudnative-pg`.
- [ ] **Immich DB** ([`fluxcd/apps/immich/`](../fluxcd/apps/immich)):
  - [ ] Add an `ObjectStore` CR (`barmancloud.cnpg.io/v1`) pointing to `s3://immich-backup/` at `https://s3.dawidde.de` using `immich-backup-s3-secrets`.
  - [ ] Replace `spec.backup.barmanObjectStore` in [`fluxcd/apps/immich/cluster.yaml`](../fluxcd/apps/immich/cluster.yaml#L38-L53) with `spec.plugins` referencing `barman-cloud.cloudnative-pg.io`.
  - [ ] Update [`fluxcd/apps/immich/backup.yaml`](../fluxcd/apps/immich/backup.yaml) to set `method: plugin` and `pluginConfiguration` pointing to the `ObjectStore`.
- [ ] **Nextcloud DB** ([`fluxcd/apps/nextcloud/`](../fluxcd/apps/nextcloud)):
  - [ ] Fix the swapped `key` and `name` fields under `s3Credentials` in [`fluxcd/apps/nextcloud/cluster.yaml`](../fluxcd/apps/nextcloud/cluster.yaml#L24-L30) (and placeholder `endpointURL`).
  - [ ] Mirror the same `ObjectStore` + `spec.plugins` + `method: plugin` setup as Immich, and ensure the `nextcloud` S3 bucket and `ExternalSecret` exist.
- [ ] Verify backups actually succeed (note the full API name—plain `backup` resolves to Longhorn):
  ```bash
  kubectl get scheduledbackup,backups.postgresql.cnpg.io -A
  kubectl -n immich describe cluster immich-database   # check Last Successful Backup
  kubectl -n nextcloud describe cluster nextcloud-database
  ```
- [ ] Confirm backup objects and WAL files appear in S3, **and test restoring once** into a temporary cluster/DB so you know your backups are actually recoverable.
- [ ] *(Optional)* Add a reusable rule/checklist item so every future CNPG database ships with an `ObjectStore` + `ScheduledBackup` from day one (and alert on `cnpg_collector_last_failed_backup_timestamp` in `monitoring`).

**Resources:**
- [cert-manager Helm Installation (OCI)](https://cert-manager.io/docs/installation/helm/)
- [Barman Cloud Plugin: Intro](https://cloudnative-pg.io/plugin-barman-cloud/docs/intro/)
- [Barman Cloud Plugin: Installation](https://cloudnative-pg.io/plugin-barman-cloud/docs/installation/)
- [Barman Cloud Plugin: Usage (`ObjectStore` & `ScheduledBackup`)](https://cloudnative-pg.io/plugin-barman-cloud/docs/usage/)

---

## Phase 3: Migrate CNI from Flannel to Cilium + Transparent Encryption

Goal: Replace Flannel (and optionally `kube-proxy`) with Cilium, and encrypt all cross-node pod-to-pod traffic via WireGuard.

- [ ] Decide on scope before starting:
  - [ ] Cilium with `kubeProxyReplacement: true` (recommended on Talos) vs keeping `kube-proxy`.
  - [ ] Confirm whether you want **Omni manifest sync** for Cilium (keeps CNI tightly coupled to cluster bootstrap in `omni/cluster-template.yaml`) vs FluxCD (note: Flux needs the CNI *already up* to run, so Omni manifest sync is usually cleaner for initial bootstrap).
- [ ] Prepare Cilium Helm values tailored for Talos:
  - [ ] `ipam.mode: kubernetes`
  - [ ] `cgroup.autoMount.enabled: false` and `cgroup.hostRoot: /sys/fs/cgroup`
  - [ ] Drop `SYS_MODULE` from `securityContext.capabilities.ciliumAgent` (Talos doesn't let pods load kernel modules)
  - [ ] `k8sServiceHost` / `k8sServicePort` set to your API server (for `kubeProxyReplacement: true`)
  - [ ] `encryption.enabled: true` and `encryption.type: wireguard`
  - [ ] `hubble.enabled: true`, `hubble.relay.enabled: true`, `hubble.ui.enabled: true` (you'll want this for Phase 4!)
- [ ] Update your Omni cluster template to:
  - [ ] Disable Flannel (`cluster.network.cni.name: none`, or `$patch: delete` on `KubeFlannelCNIConfig` on Talos v1.14+).
  - [ ] Disable `kube-proxy` if using `kubeProxyReplacement: true`.
  - [ ] Include the rendered Cilium manifest in `kubernetes.manifests` if using Omni manifest sync.
  - [ ] If any firewall is enabled between nodes, allow UDP `51871` (WireGuard) and UDP `8472` (VXLAN, if using tunnel mode).
- [ ] Review `omnictl cluster template diff`, schedule a brief maintenance window, and apply with `omnictl cluster template sync`.
- [ ] Verify Cilium and WireGuard encryption:
  ```bash
  cilium status --wait
  cilium encrypt status
  cilium connectivity test   # optional thorough sanity check
  ```
- [ ] Confirm existing apps (`immich`, `nextcloud`, `longhorn`, OpenBao/ESO, `monitoring`, `newt`) all reconnect cleanly across both nodes.

> [!NOTE]
> **WireGuard vs. Mutual Authentication:**
> WireGuard encrypts **all cross-node** pod-to-pod traffic transparently (`192.168.178.4` ↔ `192.168.178.5`), but same-node pod traffic never leaves the host kernel. If you later want cryptographic workload identity (SPIFFE/SPIRE) enforced *even between pods on the same node*, enable Cilium **Mutual Authentication** as an optional follow-up step (`authentication.mutual.spire.enabled: true`).

**Resources:**
- [Sidero Labs: Deploying Cilium on Talos](https://docs.siderolabs.com/kubernetes-guides/cni/deploying-cilium)
- [Cilium: WireGuard Transparent Encryption](https://docs.cilium.io/en/stable/security/network/encryption-wireguard/)
- [Cilium: Hubble Observability](https://docs.cilium.io/en/stable/observability/hubble/)
- [Cilium: Mutual Authentication (Optional, SPIFFE/SPIRE)](https://docs.cilium.io/en/stable/network/servicemesh/mutual-authentication/mutual-authentication/)

---

## Phase 4: Lock Down Pod-to-Pod Traffic (Network Policies)

Goal: Explicit "who can talk to who" rules across namespaces—starting with visibility, then default-deny + allowlists.

- [ ] Use **Hubble** (CLI or UI) for a few days to observe real traffic flows before blocking anything:
  ```bash
  hubble observe --verdict FORWARDED
  hubble observe --verdict DROPPED   # after applying policies
  ```
- [ ] Start with **audit mode / dry-run** or roll out **one namespace at a time** (e.g., `immich` first, leave `kube-system` and `longhorn-system` for last).
- [ ] For each app namespace (e.g., `immich`, `nextcloud`, `karakeep`, `jellyfin`, `meilisearch`, `fluxer`):
  - [ ] Add a **default-deny** ingress & egress `CiliumNetworkPolicy` (or standard `NetworkPolicy`).
  - [ ] Explicitly allow:
    - [ ] DNS egress (`kube-system` CoreDNS UDP/TCP `53`).
    - [ ] Internal app → its own DB/cache (e.g., `immich` server → `immich-database-rw:5432`).
    - [ ] Ingress/tunnel traffic from `newt` (Pangolin tunnel) only to the app's HTTP port.
    - [ ] Required external egress (e.g., `s3.dawidde.de:443` for backups, OpenBao for ESO, OIDC `pocket-id`, image/metadata APIs if needed).
    - [ ] Scraping/telemetry from `monitoring` / `alloy` if applicable.
- [ ] Verify nothing broke by watching `hubble observe --verdict DROPPED` and testing each app (including triggering a manual CNPG backup to confirm S3 egress still works!).
- [ ] Commit all policies in each app's `fluxcd/apps/<app>/` directory so everything stays GitOps-managed.
- [ ] *(Optional)* Enable Cilium **Mutual Authentication** (SPIRE) and add `authentication: { mode: "required" }` to sensitive `CiliumNetworkPolicy` rules (like app → Postgres).

**Resources:**
- [Cilium: Network Policy Documentation](https://docs.cilium.io/en/stable/security/policy/)
- [Cilium: Hubble Observability](https://docs.cilium.io/en/stable/observability/hubble/)
- [Cilium: Mutual Authentication](https://docs.cilium.io/en/stable/network/servicemesh/mutual-authentication/mutual-authentication/)

---

## Phase 5: Ongoing Maintenance Check

- [ ] Confirm [`renovate.json`](../renovate.json) tracks chart updates for `cert-manager`, `plugin-barman-cloud`, and `cilium`.
- [ ] Set a reminder to periodically test a DB restore from `s3://immich-backup/` (and `nextcloud`).
- [ ] Keep Omni cluster template & Talos/Kubernetes versions updated via `omnictl cluster template diff` + `sync`.
