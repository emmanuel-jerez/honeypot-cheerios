# Remote access with Tailscale on OPNsense

As of 2026-12-15. Checked against the Tailscale and OPNsense documentation, and run in the lab on 2026-12-09 through step 3. Step 4 (isolation tests) passed from Site 2 on Emmanuel's laptop on 2026-12-15. Oscar set up the tailnet, policy, and OPNsense side; each of us joined our own laptop. The decision and its reasons are in [ADR 0006](../adr/0006-remote-access.md).

This gives both laptops, from Site 1 or Site 2, access to the lab's management network (`10.10.1.0/24`) and nothing else. It is the first stage; OpenVPN with TOTP replaces it later.

## Progress

| Step | Status |
|---|---|
| Before you start | ✅ OPNsense built through step 7 (lab networks and `SITE1_HOME` block rules verified 2026-12-15); step 8 lab VM isolation tests still open while lab networks are empty. MFA confirmed on for Oscar's sign-in account on 2026-12-10 and Emmanuel's on 2026-12-15. Fresh Proxmox snapshot of OPNsense saved 2026-12-15 |
| 1. Tailnet and policy | ✅ 2026-12-09. Device approval on; the grants policy below saved, and its preview showed only the three allowed ports |
| 2. Tailscale on OPNsense | ✅ 2026-12-09. Joined with a single-use tagged key; only `10.10.1.0/24` advertised and approved; tagged `tag:lab-router` |
| 3. Interface, rules, laptops | ✅ 2026-12-09. TAILSCALE interface and four rules in place. Both laptops joined, approved, and reached the management network |
| 4. Prove it | ✅ 2026-12-15. Passed from Site 2 on Emmanuel's laptop (Emmanuel ran all allow/block, `nmap`, IPv4/IPv6, and Tailscale-off checks; Oscar monitored OPNsense and Tailscale at Site 1). Oscar also created a separate `emmanuel` Linux account with `sudo` and Emmanuel's Mac SSH public key on Proxmox; Emmanuel verified SSH login over Tailscale and updated his password |

## Before you start

- The [OPNsense VM](opnsense-vm.md) is built, updated, and its isolation tests have passed. Until this runbook is done, OPNsense can only be reached from a laptop at Site 1.
- Each of us has the account we'll sign in to Tailscale with, **with MFA turned on in that account**. Tailscale has no two-factor of its own; it relies on the account. An account without MFA is a tunnel without MFA.
- Never commit auth keys, the tailnet name, sign-in emails, Tailscale addresses, the real policy file, or screenshots of the admin console.

## 1. Create the tailnet and lock it down

1. One of us creates the tailnet and invites the other under **Users → Invite users**, using the exact email the other person will sign in with. Pick the role on purpose: Member can use the tunnel; Admin can also approve devices and edit the policy.
2. **Settings → Device management**: turn on **device approval**, so a new device can't send traffic until an admin approves it.
3. **Access controls**: switch to the JSON editor, select everything, and replace the default policy. The default lets every device reach every other. Tailscale now recommends `grants` over the older `acls` format. Fill in the placeholders in the console only; this file keeps placeholders:

   ```jsonc
   {
     // The two people allowed in: the exact identities on the Users page.
     "groups": {
       "group:lab-admins": ["PERSON1-LOGIN@example.com", "PERSON2-LOGIN@example.com"],
     },

     // Marks OPNsense as a server, not one person's device.
     "tagOwners": {
       "tag:lab-router": ["group:lab-admins"],
     },

     // The only allowed connections. Everything else is denied,
     // including anything reaching the laptops.
     "grants": [
       { "src": ["group:lab-admins"], "dst": ["10.10.1.1/32"], "ip": ["tcp:443"] },
       { "src": ["group:lab-admins"], "dst": ["10.10.1.2/32"], "ip": ["tcp:22", "tcp:8006"] },
     ],

     // Checked on every save; a policy that breaks them won't save.
     // Use the Site 1 router's internal address in the last deny entry.
     "tests": [
       {
         "src": "PERSON1-LOGIN@example.com",
         "accept": ["10.10.1.1:443", "10.10.1.2:22", "10.10.1.2:8006"],
         "deny": ["10.10.1.2:80", "10.10.10.1:443", "SITE1-ROUTER-INTERNAL-IP:443"],
       },
       {
         "src": "PERSON2-LOGIN@example.com",
         "accept": ["10.10.1.1:443", "10.10.1.2:22", "10.10.1.2:8006"],
         "deny": ["10.10.1.2:80", "10.10.10.1:443", "SITE1-ROUTER-INTERNAL-IP:443"],
       },
     ],
   }
   ```

   A named group is narrower than `autogroup:member`: anyone invited by mistake gets nothing until added here. The **Preview rules** tab should show only `10.10.1.1/32:443`, `10.10.1.2/32:22`, and `10.10.1.2/32:8006`.

## 2. Install Tailscale on OPNsense

1. Admin console → **Settings → Keys → Generate auth key**: not reusable, 1-day expiry, not ephemeral, not pre-approved, tagged `tag:lab-router`. Paste it straight into OPNsense in step 4 and store it nowhere else.
2. System → Firmware → Plugins: tick community plugins and install `os-tailscale`. Check the plugin's version and changelog first.
3. VPN → Tailscale → Settings: enable it. Leave **Advertise exit node** and **Accept subnet routes** unticked, and **Disable SNAT** unticked. Add `10.10.1.0/24` as the only advertised subnet.
4. VPN → Tailscale → Authentication: paste the key and save. Status should show it connected.
5. In the admin console, approve the machine and its `10.10.1.0/24` route. Tagged machines have key expiry off by default; confirm it says so. Leave expiry on for the laptops. Revoke the auth key once used.
6. Source NAT stays on. The Proxmox host has no gateway on the management network, so without it the host couldn't reply to the laptops. The trade-off is that lab logs show OPNsense as the source; the Tailscale admin console shows which device connected.

## 3. Give Tailscale its own interface and rules

The plugin doesn't assign its `tailscale0` interface or add firewall rules.

1. Interfaces → Assignments: add `tailscale0`. Then open the new interface, tick **Enable Interface**, name it `TAILSCALE`, and leave IPv4 and IPv6 configuration at **None**. Save and **Apply**. It has no MAC address, which is normal for a tunnel. Toggling it on and off repeatedly left it shown red under Assignments for a while on 2026-12-09, though it worked; it then appeared in the rules page.
2. OPNsense 26.7 creates rules on a single **Firewall → Rules** page: choose TAILSCALE in the interface selector, then add these in order, so the block rule is last. Leave every field not listed at its default; in particular, leave **Source Port** empty.

   | Field | Rule 1 | Rule 2a | Rule 2b | Rule 3 |
   |---|---|---|---|---|
   | Action | Pass | Pass | Pass | Block |
   | Interface (rule) | TAILSCALE | TAILSCALE | TAILSCALE | TAILSCALE |
   | Direction | in | in | in | in |
   | Version | IPv4 | IPv4 | IPv4 | IPv4+IPv6 |
   | Protocol | TCP | TCP | TCP | any |
   | Source (Single host or Network) | `100.64.0.0/10` | `100.64.0.0/10` | `100.64.0.0/10` | any |
   | Destination | `10.10.1.1/32` | `10.10.1.2/32` | `10.10.1.2/32` | any |
   | Destination Port | 443 | 22 | 8006 | (empty) |
   | Log | ✅ | ✅ | ✅ | ✅ |
   | Description | Tailscale to OPNsense web UI | Tailscale to Proxmox SSH | Tailscale to Proxmox web UI | Block all other Tailscale traffic |

   The final block also covers the Site 1 home network, the OPNsense WAN address, and the other lab networks, so don't add pass rules for any of them. These rules and the Tailscale policy allow the same three ports on purpose: if either has a mistake, the other still blocks.
3. On each laptop, install Tailscale, sign in with the invited account, and wait for approval.
   - **macOS:** allow the VPN configuration when asked. **Use Tailscale subnets** in the menu bar must be ticked (the default).
   - **Ubuntu:** run `sudo tailscale set --accept-routes`; Linux doesn't accept subnet routes by default.
   - **Already in another tailnet:** add the lab as a second account (menu bar account menu → Add account, or `tailscale login` on Linux) and switch to it for lab work. A device is in one tailnet at a time. If the laptop doesn't appear on the Machines page, it usually signed in to its own tailnet or with a different identity than the one invited.

## 4. Prove it

Record the results for each laptop, from Site 2 and, if possible, a phone hotspot. Not from the Site 1 home network: there the laptop reaches the router directly, so the "must fail" tests would prove nothing. Don't record addresses. Watch Firewall → Log Files → Live View meanwhile; some tests are stopped earlier by the Tailscale policy and won't appear there.

Port tests: `nc -zv -G 3 <address> <port>` on macOS, `nc -zv -w 3 <address> <port>` on Linux, `Test-NetConnection <address> -Port <port>` on Windows.

**Must work:**
- `https://10.10.1.1` (OPNsense) and `https://10.10.1.2:8006` (Proxmox).
- `ssh <user>@10.10.1.2` (use each admin's own Linux account with SSH key auth rather than sharing `root`).

**Must fail:**
- The Site 1 router's internal address on ports 443 and 80, another device on the Site 1 home network, and the OPNsense WAN address.
- Any address on the other lab networks (`10.10.10.0/24` to `10.10.40.0/24`), for example `10.10.10.1` port 443.
- Other ports on `10.10.1.1` and `10.10.1.2`: `nmap -Pn --top-ports 100 10.10.1.1 10.10.1.2` should show only 443 on `.1`, and 22 and 8006 on `.2`. The scan targets only those two lab addresses.
- The OPNsense machine's own Tailscale IPv4 and IPv6 addresses (the `100.64.0.0/10` and `fd7a:115c:a1e0::/48` ranges), and the other laptop over its Tailscale IPv4 or IPv6 address.
- With Tailscale turned off on the laptop, `10.10.1.1` and `10.10.1.2` from Site 2.

Also check the admin console: OPNsense advertises only `10.10.1.0/24`, isn't an exit node, and has no unapproved devices.

## Sources

- [Using OPNsense with Tailscale](https://tailscale.com/kb/1097/install-opnsense)
- [Tailscale device approval](https://tailscale.com/kb/1099/device-approval)
- [Tailscale multifactor authentication](https://tailscale.com/docs/multifactor-auth)
- [Tailscale security best practices](https://tailscale.com/kb/1196/security-hardening)
- [Tailscale grants syntax](https://tailscale.com/docs/reference/syntax/grants) and [policy file syntax](https://tailscale.com/docs/reference/syntax/policy-file)
- [OPNsense manual: Rules](https://docs.opnsense.org/manual/firewall.html)

The interface name, rule set, policy, and tests are this project's design, not from either vendor's documentation.
