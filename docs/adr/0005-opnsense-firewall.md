# 0005. OPNsense as the lab firewall

- Status: Accepted 2026-12-02 by Emmanuel and Oscar
- Date: 2026-12-02

## Context

The plan left the firewall open: a FortiGate VM trial or OPNsense. The firewall separates the lab networks, keeps the lab away from the home network it sits on, and now also ends the remote-access tunnel ([ADR 0006](0006-remote-access.md)). Since November 25, 2026, the Proxmox host has been at Site 1. The router there is a consumer home router.

## Options considered

- **OPNsense VM on the Proxmox host.** Chosen. Free with no trial limits, regular security updates, and it already has a [runbook](../runbooks/opnsense-vm.md). It has built-in TOTP two-factor login, scheduled firewall rules, OpenVPN, and a Tailscale plugin, which covers both stages of ADR 0006. Its logs can go to Wazuh for project 2.
- **FortiGate VM trial.** Closer to what many companies run, but the trial is limited and time-boxed, which doesn't fit a twelve-week project that may be rebuilt.
- **The Site 1 home router as the firewall.** Already there and free, but it can't separate lab networks, can't require two-factor login on a VPN, and doesn't send logs Wazuh can use. Consumer router firmware also tends to get fewer and slower security updates. It stays as the home network's router and does nothing lab-specific.
- **A dedicated hardware firewall** (a small appliance or mini PC running OPNsense). Keeps remote access up even when the Proxmox host is down, but costs money the lab budget hasn't settled, and the host's RAM upgrade comes first.

## Decision

OPNsense runs as a VM on the Proxmox host, built from the [OPNsense runbook](../runbooks/opnsense-vm.md). The home router at Site 1 has no lab role. If the OpenVPN stage of ADR 0006 needs a port forward, the router forwards that one port to OPNsense and nothing else.

## Trade-offs

The firewall shares the host with everything it protects. If the host or the VM is down, the lab and remote access are both down, and the host has no remote management card, so someone at Site 1 has to restart it. A misconfigured VM network could also put lab traffic on the home network, which is why the runbook's isolation tests must pass before any other VM joins.

## Revisit when

Remote access needs to survive a host outage, the budget allows a dedicated firewall, or a project needs FortiGate experience specifically.

## Sources

- [OPNsense two-factor authentication](https://docs.opnsense.org/manual/two_factor.html)
- [OPNsense SSL VPN road warrior setup](https://docs.opnsense.org/manual/how-tos/sslvpn_client.html)
- [Using OPNsense with Tailscale](https://tailscale.com/kb/1097/install-opnsense)
