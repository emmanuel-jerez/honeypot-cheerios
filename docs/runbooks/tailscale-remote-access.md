# Remote access with Tailscale on OPNsense

As of 2026-12-02. Checked against the Tailscale and OPNsense documentation, not yet run in the lab. Oscar owns the OPNsense side; both of us set up our own laptops and accounts. The decision and its reasons are in [ADR 0006](../adr/0006-remote-access.md).

This gives both laptops, from Site 1 or Site 2, access to the lab's management network (`10.10.1.0/24`) and nothing else. It is the first stage; OpenVPN with TOTP replaces it later.

## Before you start

- The [OPNsense VM](opnsense-vm.md) is built, updated, and its isolation tests have passed. Until this runbook is done, OPNsense can only be reached from a laptop at Site 1.
- Each of us has the account we'll sign in to Tailscale with, **with MFA turned on in that account**. Tailscale has no two-factor of its own; it relies on the account. An account without MFA is a tunnel without MFA.
- Never commit auth keys, the tailnet name, Tailscale addresses, or screenshots of the admin console.

## 1. Create the tailnet and lock it down

1. One of us creates the tailnet and invites the other.
2. In the admin console, under device management settings, turn on **device approval**, so a new device can't send traffic until an admin approves it.
3. Replace the default access policy, which lets every device reach every other. Something like the following lets members reach only the management services, and lets nothing reach the laptops. Check the syntax against Tailscale's current policy docs before saving:

   ```json
   {
     "acls": [
       {
         "action": "accept",
         "src": ["autogroup:member"],
         "dst": ["10.10.1.0/24:22,443,8006"]
       }
     ]
   }
   ```

## 2. Install Tailscale on OPNsense

1. System → Firmware → Plugins: install `os-tailscale`. Check the plugin's version and changelog first.
2. VPN → Tailscale → Settings: enable it, and add `10.10.1.0/24` as the only advertised route. Do not enable it as an exit node.
3. Sign it in, then approve the device and the subnet route in the admin console.
4. In the admin console, turn off key expiry **for the OPNsense machine only**, so the tunnel doesn't drop when its key expires. Leave expiry on for the laptops.
5. Leave source NAT on (the plugin's default). The Proxmox host has no gateway on the management network, so without it the host couldn't reply to the laptops. The trade-off is that lab logs show OPNsense as the source; the Tailscale admin console shows which device connected.

## 3. Give Tailscale its own interface and rules

The plugin doesn't assign its `tailscale0` interface or add firewall rules.

1. Interfaces → Assignments: add `tailscale0`, enable it, and name it `TAILSCALE`. Leave IPv4 and IPv6 configuration at **None**.
2. Firewall → Rules → TAILSCALE, in this order:
   - Pass TCP from `100.64.0.0/10` to `10.10.1.1` port 443 (OPNsense web interface).
   - Pass TCP from `100.64.0.0/10` to `10.10.1.2` ports 22 and 8006 (Proxmox SSH and web interface).
   - Block everything else, IPv4 and IPv6, and log it.

   The final block also covers the Site 1 home network, the OPNsense WAN address, and the other lab networks, so don't add pass rules for any of them.
3. On each laptop, install Tailscale, sign in, and wait for approval.

## 4. Prove it

Record the results for each laptop, from Site 2 and, if possible, a phone hotspot. Don't record addresses.

**Must work:**
- `https://10.10.1.1` (OPNsense) and `https://10.10.1.2:8006` (Proxmox).
- `ssh root@10.10.1.2`.

**Must fail:**
- The Site 1 router, another device on the Site 1 home network, and the OPNsense WAN address.
- Any address on the other lab networks (`10.10.10.0/24` to `10.10.40.0/24`) once they have machines.
- Other ports on `10.10.1.1` and `10.10.1.2`, for example an `nmap` scan of the two addresses' top ports through the tunnel. The scan targets only those two lab addresses.
- The OPNsense machine's Tailscale IPv6 address (the `fd7a:115c:a1e0::/48` range), and reaching the other laptop over its Tailscale IPv4 or IPv6 address.
- With Tailscale turned off on the laptop, `10.10.1.1` and `10.10.1.2` from Site 2.

Also check the admin console: OPNsense advertises only `10.10.1.0/24`, isn't an exit node, and has no unapproved devices.

## Sources

- [Using OPNsense with Tailscale](https://tailscale.com/kb/1097/install-opnsense)
- [Tailscale device approval](https://tailscale.com/kb/1099/device-approval)
- [Tailscale multifactor authentication](https://tailscale.com/docs/multifactor-auth)
- [Tailscale security best practices](https://tailscale.com/kb/1196/security-hardening)

The interface name, rule set, and tests are this project's design, not from either vendor's documentation.
