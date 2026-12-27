# Terraform Stacks

The [`terraform/`](../terraform) directory contains independent Terraform root modules for virtualization, reverse-proxy routing, and identity management.

| Stack | Provider | Managed In CI | Purpose |
| --- | --- | --- | --- |
| [`terraform/incus`](../terraform/incus) | `lxc/incus` (`1.2.1`) | No (local) | Provisions VMs on `thor` (`https://192.168.178.3:8443`) |
| [`terraform/pangolin`](../terraform/pangolin) | `stackopshq/pangolin` (`1.7.1`) | Lint only | Manages Pangolin sites & public HTTP resource routes (`org_id = "homelab"`) |
| [`terraform/pocket-id`](../terraform/pocket-id) | `pocket-id/pocketid` (`3.2.0`) | Lint + Plan/Apply | Manages Pocket ID groups & OIDC clients |
| [`terraform/rustfs`](../terraform/rustfs) | — | No | Empty placeholder directory |

> Both `pangolin` and `pocket-id` require Terraform `>= 1.9.0`.

## `incus` Stack

Connects to the `thor` remote (`https://192.168.178.3:8443`) with `incus_api_key` and attaches all VMs to the `br0` bridged interface and `vm-disks` storage pool.

VM sizing is defined in [`terraform/incus/terraform.tfvars`](../terraform/incus/terraform.tfvars):

| VM | Sockets / Cores / Threads | Memory | Root Disk | MAC Address | Boot Source |
| --- | --- | --- | --- | --- | --- |
| `talos-controlplane` | 1 / 4 / 2 | 8196 MiB | 20 GiB | `BC:24:11:7D:B5:B6` | `/home/dawid/talos.iso` (`boot.priority = 9`, root = `10`) |
| `talos-worker` | 1 / 10 / 5 | 16384 MiB | 60 GiB | `BC:24:11:F4:67:6D` | `/home/dawid/talos.iso` (`boot.priority = 9`, root = `10`) |
| `home-assistant` | 1 / 4 / 8 | 8192 MiB | 40 GiB | `b2:79:6d:b8:35:f4` | `/tmp/haos.qcow2` + `/tmp/haos-metadata.tar.gz` |

Required variable: `incus_api_key` (sensitive).

## `pangolin` Stack

API endpoint: `https://api.pangolin.${var.base_domain}` (`org_id = "homelab"`).

### Sites

- `Heimdall` ([`sites/heimdall.tf`](../terraform/pangolin/sites/heimdall.tf)) — tunnel agent running as a Docker container on `heimdall`.
- `Thor` ([`sites/thor.tf`](../terraform/pangolin/sites/thor.tf)) — tunnel agent running inside the Talos Kubernetes cluster (`newt` namespace).

### Routed Resources

All resources use `domain_id = "domain1"`, `mode = "http"`, and `sso = false` (apps handle their own auth/OIDC where applicable):

| Subdomain | Site | Target | Port | Healthcheck Path | Source |
| --- | --- | --- | --- | --- | --- |
| `fluxer` | `Thor` | `fluxer.fluxer.svc.cluster.local` | `8080` | `/` | [`resources/fluxer.tf`](../terraform/pangolin/resources/fluxer.tf) |
| `immich` | `Thor` | `immich-server.immich.svc.cluster.local` | `2283` | `/api/server/ping` | [`resources/immich.tf`](../terraform/pangolin/resources/immich.tf) |
| `jellyfin` | `Thor` | `jellyfin.jellyfin.svc.cluster.local` | `8096` | `/health` | [`resources/jellyfin.tf`](../terraform/pangolin/resources/jellyfin.tf) |
| `longhorn` | `Thor` | `longhorn-frontend.longhorn-system.svc.cluster.local` | `80` | — (`pangolin_site_resource`) | [`resources/longhorn.tf`](../terraform/pangolin/resources/longhorn.tf) |
| `nextcloud` | `Thor` | `nextcloud.nextcloud.svc.cluster.local` | `8080` | `/status.php` | [`resources/nextcloud.tf`](../terraform/pangolin/resources/nextcloud.tf) |
| `omni` | `Heimdall` | `omni` | `8080` | `/` | [`resources/omni.tf`](../terraform/pangolin/resources/omni.tf) |
| `api.omni` | `Heimdall` | `omni` | `8090` | disabled | [`resources/omni.tf`](../terraform/pangolin/resources/omni.tf) |
| `kube.omni` | `Heimdall` | `omni` | `8100` | `/` | [`resources/omni.tf`](../terraform/pangolin/resources/omni.tf) |
| `openbao` | `Heimdall` | `openbao` | `8200` | `/v1/sys/health` | [`resources/openbao.tf`](../terraform/pangolin/resources/openbao.tf) |
| `pocket-id` | `Heimdall` | `pocket-id` | `1411` | `/` | [`resources/pocket-id.tf`](../terraform/pangolin/resources/pocket-id.tf) |

Required variables: `base_domain`, `pangolin_api_key` (sensitive).

## `pocket-id` Stack

API endpoint: `https://pocket-id.${var.base_domain}`.

### Groups

- `admins` (`Admins`) — [`groups/admins.tf`](../terraform/pocket-id/groups/admins.tf)
- `users` (`Users`) — [`groups/users.tf`](../terraform/pocket-id/groups/users.tf)

### OIDC Clients

| Client | Launch URL | Callback URL(s) | Allowed Groups | Notes | Source |
| --- | --- | --- | --- | --- | --- |
| `Immich` | `https://immich.${base_domain}/` | `/auth/login`, `/user-settings`, `app.immich:///oauth-callback` | `admins`, `users` | — | [`oidc-clients/immich.tf`](../terraform/pocket-id/oidc-clients/immich.tf) |
| `Omni` | `https://omni.${base_domain}/` | `/oidc/consume` | `admins` | `pkce_enabled = false` | [`oidc-clients/omni.tf`](../terraform/pocket-id/oidc-clients/omni.tf) |
| `Openbao` | `https://openbao.${base_domain}/` | *(none configured)* | `admins` | — | [`oidc-clients/openbao.tf`](../terraform/pocket-id/oidc-clients/openbao.tf) |
| `RustFS` | `https://rustfs.${base_domain}/` | `/rustfs/admin/v3/oidc/callback/default` | `admins` | — | [`oidc-clients/rustfs.tf`](../terraform/pocket-id/oidc-clients/rustfs.tf) |

Required variables: `base_domain`, `pocket_id_api_key` (sensitive).

## CI/CD & Encrypted State

[`.github/workflows/terraform.yaml`](../.github/workflows/terraform.yaml) triggers on pushes/PRs affecting `terraform/pangolin/**` or `terraform/pocket-id/**` (and `workflow_dispatch`):

1. **`tflint` job**: Runs `tflint` for both `pangolin` and `pocket-id`.
2. **`terraform` job**: Currently configured with `matrix.stack: [ pocket-id ]` only (`pangolin` is linted but not automatically applied yet).
3. **State storage**: Instead of an external backend, Terraform state is encrypted with `age` and uploaded as a GitHub Actions artifact named `tfstate-<stack>` with **90-day retention**. On each run, the latest unexpired artifact is downloaded, decrypted with `TF_STATE_AGE_KEY`, planned/applied (on push to `main`), re-encrypted, and re-uploaded.

Required GitHub Actions configuration:

| Type | Name | Used For |
| --- | --- | --- |
| Variable | `BASE_DOMAIN` | `TF_VAR_base_domain` |
| Secret | `POCKET_ID_API_KEY` | `TF_VAR_pocket_id_api_key` |
| Secret | `PANGOLIN_API_KEY` | `TF_VAR_pangolin_api_key` |
| Secret | `TF_STATE_AGE_KEY` | Decrypting/re-encrypting `terraform.tfstate.age` |

> **Important**: Because GitHub Actions artifacts expire after 90 days, ensure a run completes periodically or back up the latest `tfstate-<stack>` artifact before expiry.

## Local Execution

```bash
cd terraform/<stack>
export TF_VAR_base_domain="dawidde.de"   # for pangolin / pocket-id
export TF_VAR_pocket_id_api_key="..."    # or TF_VAR_pangolin_api_key / TF_VAR_incus_api_key
terraform init
terraform plan
```
