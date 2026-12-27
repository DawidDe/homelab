# NixOS Infrastructure

The [`nixos/`](../nixos) directory contains a single NixOS flake defining all bare-metal hosts and the Raspberry Pi 4 SD image.

## Flake Inputs & Outputs

Defined in [`nixos/flake.nix`](../nixos/flake.nix):

| Input | Source | Notes |
| --- | --- | --- |
| `nixpkgs` | `github:nixos/nixpkgs/nixos-26.11` | Used by `thor`, `heimdall`, `heimdall-image` |
| `nixpkgs-unstable` | `github:nixos/nixpkgs/nixos-unstable` | Used by `odin` |
| `disko` | `github:nix-community/disko` | Declarative disk partitioning (`odin`, `thor`) |
| `nixos-hardware` | `github:nixos/nixos-hardware/master` | Hardware profiles |
| `sops-nix` | `github:Mic92/sops-nix` | Runtime secret decryption (`thor`, `heimdall`, `heimdall-image`) |
| `comin` | `github:nlewo/comin` | Pull-based NixOS GitOps (`thor`, `heimdall`) |
| `basalt` | `github:MegalithOfficial/basalt-launcher` | Passed via `specialArgs` to `odin` |

| `nixosConfigurations` Output | System | Purpose |
| --- | --- | --- |
| `heimdall` | `aarch64-linux` | Running Raspberry Pi 4 edge host (with `sops-nix` + `comin`) |
| `heimdall-image` | `aarch64-linux` | Uncompressed SD card image for initial `heimdall` provisioning (`age.generateKey = true`) |
| `thor` | `x86_64-linux` | Storage & Incus virtualization server (with `disko` + `sops-nix` + `comin`) |
| `odin` | `x86_64-linux` | Desktop workstation (with `disko` + `aarch64-linux` binfmt emulation) |

## Hosts

### `heimdall` (Edge, Identity, Secrets, Observability)

Configuration: [`nixos/hosts/heimdall/`](../nixos/hosts/heimdall) (`configuration.nix`, `default.nix`, `image.nix`, `packages.nix`).

- Runs Docker with `virtualisation.oci-containers.backend = "docker"` ([`docker.nix`](../nixos/modules/virtualization/docker.nix)).
- `sops.age.generateKey = false` in `configuration.nix` (expects key at `/var/lib/sops-nix/key.txt`, generated on first boot by `image.nix`).
- Firewall uses `nftables` ([`firewall.nix`](../nixos/modules/core/firewall.nix)).
- SSH restricts logins to user `dawid` with key-only auth from `192.168.178.67` and `192.168.178.45` on `end0`/`br0` ([`ssh.nix`](../nixos/modules/core/ssh.nix)).
- Comin automatically tracks `main` under `repositorySubdir = "nixos"` ([`comin.nix`](../nixos/modules/core/comin.nix)).

#### OCI Containers on `heimdall`

| Container | Module | Image | UID:GID | Docker Network(s) | Host Ports / Firewall | Volumes / Mounts | SOPS Secrets |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `cloudflare-ddns` | [`cloudflare-ddns.nix`](../nixos/modules/containers/cloudflare-ddns.nix) | `ghcr.io/timothymiller/cloudflare-ddns:2.3.1` | `2003:2003` | default | — | — | `cloudflare-ddns.env` |
| `pangolin` | [`pangolin.nix`](../nixos/modules/containers/pangolin.nix) | `ghcr.io/fosrl/pangolin:ee-1.29.0` | `2000:2000` | `pangolin` | — | `/opt/pangolin/config:/app/config` | `pangolin-config.yml` |
| `gerbil` | [`pangolin.nix`](../nixos/modules/containers/pangolin.nix) | `ghcr.io/fosrl/gerbil:1.6.1` | default | `pangolin` | `80/tcp`, `443/tcp`, `21820/udp`, `51820/udp` | `/opt/pangolin/config:/var/config` | — (uses `NET_ADMIN`, `SYS_MODULE`) |
| `traefik` | [`pangolin.nix`](../nixos/modules/containers/pangolin.nix) | `ghcr.io/traefik/traefik:v3.8.3` | `2000:2000` | `container:gerbil` | shared with `gerbil` | `/opt/pangolin/config/traefik`, `letsencrypt`, `logs`, `plugins` | `traefik-dynamic_config.yml`, `traefik-traefik_config.yml` |
| `newt` | [`newt.nix`](../nixos/modules/containers/newt.nix) | `ghcr.io/fosrl/newt:1.22.2` | default | `pangolin`, `pocket-id`, `openbao`, `omni`, `prometheus`, `grafana`, `loki`, `supertokens_supertokens` | — | — | `newt.env` |
| `pocket-id` | [`pocket-id.nix`](../nixos/modules/containers/pocket-id.nix) | `ghcr.io/pocket-id/pocket-id:v3.4.0` | `2001:2001` | `pocket-id` | — | `/opt/pocket-id:/app/data` | `pocket-id.env` |
| `openbao` | [`openbao.nix`](../nixos/modules/containers/openbao.nix) | `ghcr.io/openbao/openbao:2.7.4` | `2002:2002` | `openbao` | — | `/opt/openbao/config.json` (generated), `/opt/openbao:/var/lib/openbao` (Raft) | — |
| `omni` | [`omni.nix`](../nixos/modules/containers/omni.nix) | `ghcr.io/siderolabs/omni:v1.15.2` | default | `omni` | `50180/udp` | `/opt/omni/sqlite`, `/opt/omni/etcd`, `/dev/net/tun` | `omni.asc`, `omni.yaml` |
| `prometheus` | [`prometheus.nix`](../nixos/modules/containers/prometheus.nix) | `ghcr.io/prometheus/prometheus:v3.17.0` | `2006:2006` | `prometheus` | — | `/opt/prometheus/data:/prometheus` (`--web.enable-remote-write-receiver`) | — |
| `grafana` | [`grafana.nix`](../nixos/modules/containers/grafana.nix) | `docker.io/grafana/grafana:13.4.1-distroless-slim` | `2007:2007` | `grafana` | — | `/opt/grafana/data:/var/lib/grafana` | — |
| `loki` | [`loki.nix`](../nixos/modules/containers/loki.nix) | `docker.io/grafana/loki:3.7.11-arm64` | `2008:2008` | `loki` | — | `/opt/loki/data:/loki` | — |

> All container images in `nixos/modules/containers/*.nix` are pinned by SHA-256 digest and updated automatically by Renovate.

### `thor` (Storage, RustFS & Incus Hypervisor)

Configuration: [`nixos/hosts/thor/`](../nixos/hosts/thor) (`configuration.nix`, `default.nix`, `disko-config.nix`, `hardware-configuration.nix`, `packages.nix`).

- **OS Disk ([`disko-config.nix`](../nixos/hosts/thor/disko-config.nix))**: Samsung SSD 840 EVO 120GB with 1G FAT32 ESP (`/boot`) and LUKS-encrypted ext4 root (`/`).
- **Networking**: Bridges `eno1` onto `br0` (DHCP, fixed MAC `54:9f:35:14:1d:30`, known IP `192.168.178.3`).
- **Storage Pool ([`default.nix`](../nixos/hosts/thor/default.nix))**:
  - `disk1` (LUKS UUID `cc60fc5c-96d9-4dbe-bee4-8cc916609068`) unlocked via SOPS secret `/run/secrets/keyfile` (`nixos/secrets/backups.key`).
  - Mounted as Btrfs (`compress=zstd:3,noatime`) at `/mnt/disks/disk1`, with monthly `btrfs.autoScrub`.
  - Pooled via `mergerfs` at `/mnt/pool` (`category.create=mfs`, `moveonenospc=true`, `minfreespace=20G`).
- **Samba Shares (TCP `445`)**:

  | Share | Path | Access | Allowed Hosts | Valid Users |
  | --- | --- | --- | --- | --- |
  | `media` | `/mnt/pool/media` | Read-only, guest OK | Any | Guest |
  | `backups` | `/mnt/pool/backups` | Read-write, no guest | `192.168.178.4`, `192.168.178.5` | `longhorn` |
  | `immich` | `/mnt/pool/immich` | Read-write, no guest | `192.168.178.4`, `192.168.178.5` | `immich` (`force user/group = immich`) |

- **RustFS ([`rustfs.nix`](../nixos/modules/services/rustfs.nix))**:
  - S3-compatible object storage backed by `/mnt/pool/rustfs`.
  - API on `:9000`, web console on `:9001` (`RUSTFS_BROWSER_REDIRECT_URL = https://rustfs.dawidde.de`).
  - Pocket ID OIDC enabled (`openid,profile,email,groups`); secrets loaded from `nixos/secrets/rustfs.env`.
- **Incus ([`incus.nix`](../nixos/modules/virtualization/incus.nix))**:
  - Trusts `incusbr0` and `br0`.
  - Allows API access (`tcp/8443`) on `br0` only from `192.168.178.67`.
- **Scheduled Shutdown ([`cron.nix`](../nixos/modules/services/cron.nix))**: Shuts down `thor` Monday–Friday at `00:00` (`Europe/Berlin`).
- **Firewall Note**: Also permits Minecraft ports (`25565/tcp`, `19132/tcp+udp`) on `end0`/`br0`.

### `odin` (Desktop Workstation)

Configuration: [`nixos/hosts/odin/`](../nixos/hosts/odin).

- Runs `nixos-unstable` with `boot.binfmt.emulatedSystems = [ "aarch64-linux" ]` for building `heimdall` images/packages locally.
- Uses AMDGPU ([`amdgpu.nix`](../nixos/modules/hardware/amdgpu.nix)), Tailscale ([`tailscale.nix`](../nixos/modules/services/tailscale.nix)), and desktop modules under [`nixos/modules/desktop/`](../nixos/modules/desktop) (`hyprland`, `greetd`, `pipewire`, `bluetooth`, `cups`, `fonts`, `keyring`, `pcscd`, `polkit`, `ratbagd`, `vr`, `xdg-portal`, `xpadneo`).

## Module Layout

| Category | Path | Modules |
| --- | --- | --- |
| Core | [`nixos/modules/core/`](../nixos/modules/core) | `comin`, `firewall`, `locale` (`Europe/Berlin`, `de_DE.UTF-8`), `ssh`, `users` |
| Hardware | [`nixos/modules/hardware/`](../nixos/modules/hardware) | `amdgpu`, `lvm` |
| Services | [`nixos/modules/services/`](../nixos/modules/services) | `cron`, `rustfs`, `smb`, `tailscale` |
| Virtualization | [`nixos/modules/virtualization/`](../nixos/modules/virtualization) | `docker`, `incus` |
| Containers | [`nixos/modules/containers/`](../nixos/modules/containers) | `cloudflare-ddns`, `grafana`, `loki`, `newt`, `omni`, `openbao`, `pangolin`, `pocket-id`, `prometheus` |
| Desktop | [`nixos/modules/desktop/`](../nixos/modules/desktop) | `bluetooth`, `cups`, `fonts`, `greetd`, `hyprland`, `keyring`, `pcscd`, `pipewire`, `polkit`, `ratbagd`, `vr`, `xdg-portal`, `xpadneo` |

### System Users (`mySystem.users`)

Defined in [`nixos/modules/core/users.nix`](../nixos/modules/core/users.nix) with fixed UID/GIDs matching container `user =` settings:

- `dawid` (admin user, `wheel` + `incus-admin`, SSH key-only)
- `omni` (`1001`), `pangolin` (`2000`), `pocket-id` (`2001`), `openbao` (`2002`), `ddns` (`2003`), `longhorn` (`2004`), `immich` (`2005`), `prometheus` (`2006`), `grafana` (`2007`), `loki` (`2008`), `media` (`20000`)

## Common Commands

```bash
# Rebuild odin locally
sudo nixos-rebuild switch --flake ./nixos#odin

# Validate all configurations (dry evaluation / check)
nix flake check ./nixos

# Build Raspberry Pi 4 SD image for heimdall (from odin with aarch64 binfmt or arm64 host)
nix build ./nixos#nixosConfigurations.heimdall-image.config.system.build.sdImage

# Check Comin GitOps status on heimdall or thor
systemctl status comin
journalctl -u comin -n 50
```

> **Note on `nixos/.github/workflows/`**: [`build-image.yml`](../nixos/.github/workflows/build-image.yml) and [`renovate.yaml`](../nixos/.github/workflows/renovate.yaml) reside inside `nixos/` from an earlier standalone-repo layout (GitHub Actions only runs workflows under root `.github/workflows/`, and `build-image.yml` still references `hosts/pi/**` and `.#nixosConfigurations.heimdall-image` from repo root).
