# 0006. Remote access: Tailscale now, OpenVPN with TOTP later

- Status: Accepted 2026-12-02 by Emmanuel and Oscar
- Date: 2026-12-02

## Context

Since November 25, 2026, the Proxmox host has been at Site 1. Emmanuel works from Site 2, so both laptops need to reach the lab's management network from either site. The plan says management is reachable only from our laptops and never the internet. We want two-factor authentication on the tunnel itself.

We need client-to-site access, meaning each laptop dials in. Joining the two home networks isn't required.

## Options considered

- **Tailscale, with OPNsense as a subnet router.** Chosen first. It needs no open port at Site 1 and works even if the internet provider puts Site 1 behind carrier-grade NAT. Two-factor comes from the account each person signs in with, and new devices can be required to get approval before joining. The cost: Tailscale's coordination servers see which device connects and when, though not the traffic, and the free plan's terms could change.
- **OpenVPN on OPNsense with TOTP.** The target. It is fully self-hosted. Each login needs a client certificate, a `tls-crypt` key that makes OPNsense drop unauthenticated packets before any login code runs, a password, and a TOTP code. The cost: Site 1's router must forward one UDP port to OPNsense, which needs a public IPv4 address and dynamic DNS, and a mistake in OPNsense's rules or a missed patch would be exposed to the internet.
- **Plain WireGuard on OPNsense.** Fast and simple, but it has no built-in two-factor, which fails our requirement.
- **Site-to-site VPN between the two homes.** More than we need. It would join both home networks, so a problem on either side could reach the other.
- **Tailscale on the Proxmox host itself.** Simpler, but traffic would skip the firewall and land on the host directly.

## Decision

**Now: Tailscale on the OPNsense VM.**

- Install the OPNsense Tailscale plugin and advertise only the management network, `10.10.1.0/24`. No other lab network, no exit node, and no route to the Site 1 home network.
- Both sign-in accounts have MFA turned on before anything joins. Device approval is on, so a new device can't send traffic until one of us approves it.
- The tailnet policy lets our laptops reach only the management network, and nothing reach our laptops.
- OPNsense gets its own interface for Tailscale, and its rules allow only the Proxmox web interface, SSH, and the OPNsense web interface. Everything else, including the home network, the OPNsense WAN address, and the other lab networks, is blocked.
- Steps and required tests are in the [remote access runbook](../runbooks/tailscale-remote-access.md).

**Later: OpenVPN with TOTP on OPNsense, then remove Tailscale.**

- Certificate, `tls-crypt`, password, and TOTP for every connection.
- The WAN rule that admits OpenVPN is active only during session times, using OPNsense's rule schedules. This narrows the window an attacker has, but it is a small extra layer, because `tls-crypt` already makes the port look closed.
- The new tunnel gets its own interface with the same access rules as Tailscale. Run both for a week, then remove Tailscale.

## Trade-offs

Tailscale relies on an outside company for sign-in and coordination, and its two-factor is only as strong as each person's account. Remote access depends on the OPNsense VM, so if the host is down nobody can fix it remotely ([ADR 0005](0005-opnsense-firewall.md)). Until Tailscale is set up, the first OPNsense steps have to be done from a laptop at Site 1.

## Switch to OpenVPN when

- Site 1 has a public IPv4 address, not carrier-grade NAT.
- OPNsense is fully patched, and the Tailscale isolation tests have passed and been recorded.
- Both of us agree we're ready. Record the switch in a new ADR that supersedes this one.

## Revisit when

Tailscale's free plan or terms change, either home's internet provider changes, or the lab gets a dedicated firewall.

## Sources

- [Using OPNsense with Tailscale](https://tailscale.com/kb/1097/install-opnsense)
- [Tailscale device approval](https://tailscale.com/kb/1099/device-approval)
- [Tailscale multifactor authentication](https://tailscale.com/docs/multifactor-auth)
- [Tailscale security best practices](https://tailscale.com/kb/1196/security-hardening)
- [OPNsense two-factor authentication](https://docs.opnsense.org/manual/two_factor.html)
- [OPNsense SSL VPN road warrior setup](https://docs.opnsense.org/manual/how-tos/sslvpn_client.html)
