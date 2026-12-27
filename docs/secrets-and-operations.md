# Secrets, Bootstrap & Operations

## Secrets Architecture

This repository uses two separate secret managers tailored to each layer:

1. **`sops-nix` + `age`** for NixOS hosts (`nixos/secrets/`).
2. **OpenBao + External Secrets Operator** for Kubernetes workloads (`vault-secret-store` → `https://openbao.dawidde.de`).

### `sops-nix` (`nixos/.sops.yaml`)

All files matching `secrets/.*$` are encrypted for three `age` recipients defined in [`nixos/.sops.yaml`](../nixos/.sops.yaml):

- `primary` — YubiKey-backed hardware age key
- `pi` — `heimdall` host key (`/var/lib/sops-nix/key.txt`)
- `thor` — `thor` host key (`/var/lib/sops-nix/key.txt`)

Encrypted files in [`nixos/secrets/`](../nixos/secrets):

| File | Format | Consumer |
| --- | --- | --- |
| `backups.key` | binary | `thor` (LUKS keyfile for `disk1`) |
| `cloudflare-ddns.env` | dotenv | `heimdall` (`cloudflare-ddns` container) |
| `keyfile.sops` | sops | Encrypted keyfile |
| `newt.env` | dotenv | `heimdall` (`newt` container) |
| `omni.asc` | raw/text | `heimdall` (`omni` GPG key) |
| `omni.yaml` | yaml | `heimdall` (`omni` config) |
| `pangolin-config.yml` | yaml | `heimdall` (`pangolin`) |
| `pocket-id.env` | dotenv | `heimdall` (`pocket-id`) |
| `rustfs.env` | dotenv | `thor` (`rustfs`) |
| `traefik-dynamic_config.yml` | yaml | `heimdall` (`traefik`) |
| `traefik-traefik_config.yml` | yaml | `heimdall` (`traefik`) |

Common commands (with the `primary` YubiKey or authorized age key):

```bash
cd nixos
sops secrets/rustfs.env
sops updatekeys secrets/*.env secrets/*.yml secrets/*.yaml
```

### OpenBao KV Paths (Kubernetes)

`ClusterSecretStore` (`vault-secret-store`) reads from OpenBao KV v2 using the token in `external-secrets-operator/vault-token`. The following secret paths and properties are referenced by `ExternalSecret` manifests (all refresh every `15s`):

| KV Path | Properties | Consuming App / Resource |
| --- | --- | --- |
| `kv/global` | `baseDomain` | `immich`, `karakeep`, `nextcloud`, `monitoring` (inactive) |
| `kv/kubernetes/longhorn` | `cifsUsername`, `cifsPassword` | `longhorn-system/longhorn-secrets` |
| `kv/kubernetes/newt` | `endpointKey`, `idKey`, `secretKey` | `newt/newt-secrets` |
| `kv/kubernetes/alloy` | `caCert`, `caKey` | `alloy/alloy-secrets` (TLS secret) |
| `kv/kubernetes/immich` | `smbUsername`, `smbPassword`, `oidcIssuerUrl`, `oidcClientId`, `oidcClientSecret`, `smtpUsername`, `smtpPassword` | `immich/immich-smb-secrets`, `immich/immich-config` |
| `kv/kubernetes/karakeep` | `oidcClientId`, `oidcClientSecret`, `smtpUsername`, `smtpPassword` | `karakeep/karakeep-values` |
| `kv/kubernetes/nextcloud` | `adminUsername`, `adminPassword`, `smtpHost`, `smtpUsername`, `smtpPassword`, `s3Host`, `s3AccessKey`, `s3SecretKey`, `dbUsername`, `dbPassword`, `redisPassword`, `collaboraAdminUsername`, `collaboraAdminPassword` | `nextcloud/*` |
| `kv/kubernetes/meilisearch` *(inactive)* | `masterKey` | `meilisearch/meilisearch-secrets` |
| `kv/kubernetes/monitoring` *(inactive)* | `caCert`, `caKey` | `monitoring/monitoring-values` |

## Cluster Bootstrap (`setup-prod.sh`)

[`setup-prod.sh`](../setup-prod.sh) currently documents Layer 3 (Kubernetes) bootstrap (Layers 1 and 2 are empty placeholders). It performs:

1. **Cilium CNI** (`1.20.3`) via Helm with `kubeProxyReplacement=true`, `ipam.mode=kubernetes`, `cgroup.autoMount.enabled=false`, `cgroup.hostRoot=/sys/fs/cgroup`, `k8sServiceHost=localhost`, and `k8sServicePort=7445` (Talos KubePrism).
2. **FluxCD bootstrap** against `dawidde/homelab`, branch `main`, path `fluxcd/clusters/production`.
3. **OpenBao token Secret** `vault-token` in namespace `external-secrets-operator`.

> **Script caveat**: `setup-prod.sh` uses `--namespace $CILIUM_NAMESPACE` without setting `CILIUM_NAMESPACE` (set it to `kube-system` before running) and expects `GITHUB_TOKEN` to be exported for `flux bootstrap`.

## CI/CD & Dependency Updates

### GitHub Actions Workflows

| Workflow | Trigger | Purpose |
| --- | --- | --- |
| [`.github/workflows/terraform.yaml`](../.github/workflows/terraform.yaml) | Push/PR to `terraform/pangolin/**`, `terraform/pocket-id/**`, manual | Runs `tflint` on `pangolin` & `pocket-id`; runs `plan`/`apply` on `pocket-id` with `age`-encrypted artifact state |
| [`.github/workflows/renovate.yaml`](../.github/workflows/renovate.yaml) | Cron `0 */6 * * *`, manual | Runs `renovatebot/github-action@v48.0.1` against the repo |

### Renovate ([`renovate.json`](../renovate.json))

Enabled managers: `nix`, `flux`, and a `custom.regex` manager matching `image = "<name>:<tag>@sha256:<digest>"` inside `*.nix` files.

- **Lock file maintenance**: Enabled (`before 4am on monday`).
- **Grouping**: All Docker/OCI image updates are grouped as `container images`.
- **Custom versioning**: `ghcr.io/fosrl/pangolin` strips the `ee-` prefix for semver comparison.
- **Automerge**: `platformAutomerge: true`; `minor`, `patch`, `pin`, and `digest` updates automerge with `ignoreTests: true` for both `docker` and `flux` managers.
