# Homelab

Declarative, GitOps-driven homelab infrastructure spanning three layers:

1. **Bare metal & edge nodes (`nixos/`)** — NixOS flakes managed via [Comin](https://github.com/nlewo/comin) with secrets encrypted using `sops-nix` and `age`.
2. **Virtualization & control-plane config (`terraform/`)** — Terraform stacks for Incus VMs, [Pangolin](https://github.com/fosrl/pangolin) reverse-proxy routes, and [Pocket ID](https://github.com/pocket-id/pocket-id) OIDC clients.
3. **Kubernetes workloads (`fluxcd/`)** — Production Talos Linux cluster running Cilium CNI, reconciled by FluxCD with secrets pulled from OpenBao via External Secrets Operator.

## Architecture

```mermaid
flowchart TB
    Internet["Internet (*.dawidde.de)"] -->|"HTTP/HTTPS + WireGuard UDP 21820/51820"| Heimdall

    subgraph Heimdall["heimdall (Raspberry Pi 4 / aarch64, NixOS)"]
        Pangolin["Pangolin + Gerbil + Traefik"]
        PocketID["Pocket ID (OIDC)"]
        OpenBao["OpenBao (Secrets / Raft)"]
        Omni["Sidero Omni (Talos Mgmt)"]
        Obs["Prometheus + Loki + Grafana"]
        DDNS["Cloudflare DDNS"]
        NewtH["Newt Tunnel Agent"]
    end

    subgraph Thor["thor (x86_64 NixOS Server, 192.168.178.3)"]
        Storage["LUKS + Btrfs + MergerFS Pool (/mnt/pool)"]
        SMB["Samba Shares (media, backups, immich)"]
        RustFS["RustFS (S3 Object Store :9000/:9001)"]
        Incus["Incus Hypervisor (br0)"]
        HA["VM: home-assistant"]

        subgraph Talos["Talos Kubernetes Cluster"]
            CP["VM: talos-controlplane"]
            WK["VM: talos-worker"]
            NewtK["Newt Tunnel Agent"]
            Apps["FluxCD Apps & Infra"]
        end

        Incus --> HA
        Incus --> CP
        Incus --> WK
        Storage --> SMB
        Storage --> RustFS
    end

    Odin["odin (x86_64 Workstation, NixOS unstable)"] -. "Admin / SSH / aarch64 binfmt" .-> Heimdall
    Odin -. "Admin / SSH / Incus :8443" .-> Thor

    Pangolin <-->|"Newt Tunnel"| NewtH
    Pangolin <-->|"Newt Tunnel"| NewtK
    Apps -->|"ESO (ClusterSecretStore)"| OpenBao
    Apps -->|"Alloy remote_write / push (mTLS)"| Obs
    Apps -->|"SMB CSI & Longhorn backups"| SMB
```

## Hosts

| Host | Role | Arch | OS / Channel | IP / Bridge | GitOps |
| --- | --- | --- | --- | --- | --- |
| `heimdall` | Edge gateway, ingress, identity, secrets, Talos control (`omni`), observability | `aarch64-linux` (RPi 4) | NixOS (`nixos-26.11`) | DHCP | Comin (`nixos/`) |
| `thor` | Hypervisor (Incus), SMB NAS, RustFS S3 storage, backup target | `x86_64-linux` | NixOS (`nixos-26.11`) | `192.168.178.3` (`br0`) | Comin (`nixos/`) |
| `odin` | Desktop workstation (Hyprland, AMDGPU, VR, Tailscale, `aarch64-linux` emulation) | `x86_64-linux` | NixOS (`nixos-unstable`) | DHCP | Manual |

See [docs/nixos.md](docs/nixos.md) for full host specs, modules, firewall rules, and container details.

## Repository Layout

```text
.
├── .github/workflows/
│   ├── renovate.yaml         # Scheduled Renovate runs (every 6h)
│   └── terraform.yaml        # TFLint + age-encrypted Terraform plan/apply
├── docs/
│   ├── nixos.md              # NixOS hosts, modules, containers, storage, Comin
│   ├── terraform.md          # Incus VMs, Pangolin routing, Pocket ID OIDC
│   ├── fluxcd.md             # Kubernetes infra, apps, storage, observability
│   └── secrets-and-operations.md  # sops-nix, OpenBao KV schema, bootstrap, CI/CD
├── fluxcd/
│   ├── clusters/production/  # FluxCD entry point (infrastructure & apps)
│   ├── infrastructure/       # Controllers (ESO, SMB CSI, Longhorn, CNPG) & configs
│   └── apps/                 # Cluster workloads (active & staged)
├── nixos/
│   ├── flake.nix             # NixOS flake for odin, thor, heimdall, heimdall-image
│   ├── .sops.yaml            # sops-nix age recipients (primary, pi, thor)
│   ├── hosts/                # Per-host configs, disko layouts, packages
│   ├── modules/              # Reusable core/hardware/desktop/services/virtualization/containers
│   └── secrets/              # SOPS-encrypted secrets (dotenv, yaml, binary, asc)
├── terraform/
│   ├── incus/                # VM provisioning on thor
│   ├── pangolin/             # Sites & public HTTP resource routing
│   ├── pocket-id/            # Groups & OIDC clients
│   └── rustfs/               # Empty placeholder directory
├── renovate.json             # Automated updates for Nix, Flux, and OCI digests
└── setup-prod.sh             # Layer 3 bootstrap script (Cilium, Flux, vault-token)
```

## Documentation

- **[NixOS Infrastructure](docs/nixos.md)** — Flake outputs, host configurations, storage/SMB layout, RustFS, `heimdall` OCI containers, Comin GitOps, and SD image builds.
- **[Terraform Stacks](docs/terraform.md)** — Incus VM definitions, Pangolin sites & routed targets, Pocket ID groups & OIDC clients, and GitHub Actions artifact state management.
- **[FluxCD & Kubernetes](docs/fluxcd.md)** — Reconciliation order, infrastructure controllers, active vs. inactive apps, CloudNativePG, storage/backups, Alloy telemetry pipeline, and manifest caveats.
- **[Secrets, Bootstrap & Operations](docs/secrets-and-operations.md)** — `sops-nix` + OpenBao secrets model, required OpenBao KV paths, cluster bootstrap steps, CI/CD workflows, and Renovate configuration.

## Automation Overview

- **NixOS (`heimdall`, `thor`)**: [Comin](nixos/modules/core/comin.nix) polls `main` of `https://github.com/dawidde/homelab.git` (`repositorySubdir = "nixos"`).
- **Kubernetes**: FluxCD reconciles `fluxcd/clusters/production` every 30 minutes (`prune: true`).
- **Terraform**: [`.github/workflows/terraform.yaml`](.github/workflows/terraform.yaml) runs TFLint on `pangolin` and `pocket-id`, and plans/applies `pocket-id` using `age`-encrypted state stored as a GitHub Actions artifact.
- **Dependency Updates**: [Renovate](renovate.json) runs every 6 hours via [`.github/workflows/renovate.yaml`](.github/workflows/renovate.yaml) for Nix inputs, Flux Helm/OCI releases, and OCI image digests in `.nix` files.
