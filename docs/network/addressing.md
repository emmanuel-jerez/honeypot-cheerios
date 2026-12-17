# Lab network addressing

As of 2026-12-16. Lab-internal IPv4 addressing only (`10.10.0.0/16`). IPv6 is disabled on the Proxmox host and set to None on all OPNsense interfaces ([OPNsense runbook](../runbooks/opnsense-vm.md)).

> **What never goes in this file:** Site 1 or Site 2 home router IPs, public IPs, Tailscale `100.x` addresses, MAC addresses, hardware serial numbers, or real email addresses. Keep any site-specific addresses needed for troubleshooting inside the shared KeePassXC vault ([ADR 0007](../adr/0007-secrets-sharing.md)).

## Subnets and bridges

| Proxmox bridge | OPNsense interface | Subnet | Gateway | Purpose |
|---|---|---|---|---|
| `vmbr0` | `WAN` (`net1`) | Site 1 DHCP | Site 1 router | Physical uplink to Site 1 home network (blocked from all lab subnets via `SITE1_HOME` alias) |
| `vmbr1` | `LAN` (`net0`) | `10.10.1.0/24` | `10.10.1.1` | Management (Proxmox and OPNsense web UIs; reachable only via Tailscale from approved laptops) |
| `vmbr10` | `SERVERS` (`net2`) | `10.10.10.0/24` | `10.10.10.1` | Clinic servers: Active Directory DC, patient portal, Postgres, Wazuh manager |
| `vmbr20` | `CLINIC` (`net3`) | `10.10.20.0/24` | `10.10.20.1` | Clinic user workstations (Windows clients) |
| `vmbr30` | `AI` (`net4`) | `10.10.30.0/24` | `10.10.30.1` | Local model server and authenticating proxy |
| `vmbr40` | `ATTACKER` (`net5`) | `10.10.40.0/24` | `10.10.40.1` | Attacker VM (Kali) and OWASP Juice Shop |
| *(tunnel)* | `TAILSCALE` (`tailscale0`) | `100.64.0.0/10` (CGNAT) | — | Remote management tunnel to `10.10.1.0/24` only ([ADR 0006](../adr/0006-remote-access.md)) |

## Static host assignments

### Management (`10.10.1.0/24`)

| IP | Hostname / role | Allowed ports (from Tailscale) | Owner | Status |
|---|---|---|---|---|
| `10.10.1.1` | `opnsense` (OPNsense firewall web UI) | `tcp/443` | Oscar | Active |
| `10.10.1.2` | `pve` (Proxmox VE host) | `tcp/22`, `tcp/8006` | Oscar | Active |

### Servers (`10.10.10.0/24`) — planned for Week 2

| IP (reserved) | Hostname / role | Owner | Status |
|---|---|---|---|
| `10.10.10.1` | OPNsense gateway | Oscar | Active |
| `10.10.10.10` | Active Directory domain controller (DNS / AD) | Oscar | Planned |
| `10.10.10.20` | Patient portal (Django Ninja + SvelteKit) | Emmanuel | Planned |
| `10.10.10.21` | Postgres (if separated from portal VM) | Emmanuel | Planned |
| `10.10.10.30` | Wazuh manager | Together | Planned |
| `10.10.10.40` | Nessus Essentials scanner | Together | Planned |

### Clinic users (`10.10.20.0/24`) — planned for Week 2

| IP (reserved) | Hostname / role | Owner | Status |
|---|---|---|---|
| `10.10.20.1` | OPNsense gateway | Oscar | Active |
| `10.10.20.100–.199` | DHCP pool for Windows clinic workstations | Oscar | Planned |

### AI (`10.10.30.0/24`) — planned for Week 2

| IP (reserved) | Hostname / role | Owner | Status |
|---|---|---|---|
| `10.10.30.1` | OPNsense gateway | Oscar | Active |
| `10.10.30.10` | Local model server + authenticating proxy (never exposed directly) | Emmanuel (software) / Oscar (GPU passthrough) | Planned |

### Attacker (`10.10.40.0/24`) — planned for Week 2

| IP (reserved) | Hostname / role | Owner | Status |
|---|---|---|---|
| `10.10.40.1` | OPNsense gateway | Oscar | Active |
| `10.10.40.10` | OWASP Juice Shop | Emmanuel | Planned |
| `10.10.40.20` | Kali / attacker VM | Together | Planned |
