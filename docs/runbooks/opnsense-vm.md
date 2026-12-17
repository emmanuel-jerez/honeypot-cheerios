# Build the OPNsense firewall VM

As of 2026-12-16. Checked against the OPNsense 26.7 and Proxmox VE 9.2 documentation, and run in the lab through step 8 on 2026-12-08 through 2026-12-16. Oscar owns this build. The firewall choice and laptop access were settled on 2026-12-02. The network layout was chosen on 2026-12-08 by Oscar and confirmed by Emmanuel on 2026-12-15. Steps 1 to 8 were run by Oscar.

## Progress

| Step | Status |
|---|---|
| 1. Bridges and host IPv6 | ✅ 2026-12-08. Five bridges created; `ip -6 addr` printed nothing after IPv6 was turned off |
| 2. Installer verified | ✅ 2026-12-08. Checksum and signature checks passed |
| 3. VM created | ✅ 2026-12-08 |
| 4. Install | ✅ 2026-12-08. ZFS, one disk |
| 5. Interfaces at the console | ✅ 2026-12-08. LAN `10.10.1.1/24`; WAN got an address from the site router |
| 6. First login and hardening | ✅ 2026-12-09. Updated to 26.7.11, IPv6 set to None on WAN and LAN, offloading confirmed off, guest agent installed and reporting to Proxmox |
| 7. Lab networks and home-network block rules | ✅ 2026-12-15. All four lab interfaces (`SERVERS`, `CLINIC`, `AI`, `ATTACKER`) verified with `.1/24` masks and IPv6 set to None. `SITE1_HOME` alias created (earlier Dec 10 note was mistaken—it had not been saved) and `Block` (`in`, Quick, IPv4+IPv6, Log) rules to `SITE1_HOME` added and applied on all four lab interfaces (Oscar) |
| 8. Snapshot, backup, isolation tests | ✅ 2026-12-16. Fresh Proxmox snapshot and encrypted OPNsense config backup saved (outside Git) on 2026-12-15. Lab VM isolation tests passed on 2026-12-16 (Oscar) across all four lab bridges (`vmbr10`, `vmbr20`, `vmbr30`, `vmbr40`) over IPv4 and IPv6 using a diskless Alpine Linux test VM (destroyed after testing): `ip -6 addr` stayed empty on the host, `ping -6 ff02::1%eth0` had 100% packet loss on every bridge, IPv6 internet was unreachable, management/cross-subnet/Site 1/OPNsense WAN probes were blocked on every bridge, and internet access was blocked on `vmbr40` (`ATTACKER`) |

Since November 25, 2026, the host has been at Site 1, so `vmbr0` and "the site network" below mean the Site 1 home network. Run these steps from a laptop at Site 1. Remote access from Site 2 comes afterwards, in the [Tailscale runbook](tailscale-remote-access.md).

## Decisions to make first

| Decision | Proposed | Alternative |
|---|---|---|
| Which firewall | **Decided:** OPNsense ([ADR 0005](../adr/0005-opnsense-firewall.md)) | FortiGate VM trial, not chosen |
| How laptops reach the Proxmox web interface | **Decided:** Tailscale on OPNsense, routing only the management network, from either site ([ADR 0006](../adr/0006-remote-access.md)). OpenVPN with TOTP replaces it later | A jump host, or limiting the site-network address to the two laptops, not chosen. The host keeps its address on `vmbr0`; whether to limit its web interface and SSH there is still open |
| How to separate lab networks | **Chosen 2026-12-08 by Oscar, waiting for Emmanuel:** one Proxmox bridge per network, with no physical port. Isolation is easy to see and explain | One VLAN-aware bridge with tags, not chosen for now. More realistic trunking practice, more to get wrong. We have a small 5-port smart switch, so this stays an option for when a physical device needs to join a lab network |
| Where the OPNsense web interface lives | **Chosen 2026-12-08 by Oscar, waiting for Emmanuel:** only on the management bridge `vmbr1`, which only OPNsense and the Proxmox host sit on. Reached through an SSH tunnel at first and through Tailscale once it is set up | A firewall rule on the WAN side for the two laptops, not chosen. Lighter, but it exposes the interface on the site network |
| Address ranges | **Chosen 2026-12-08 by Oscar, waiting for Emmanuel:** `10.10.0.0/16`, one `/24` per network. Checked that day: it overlaps neither the Site 1 home network nor Site 2's, which matters because laptops at Site 2 route `10.10.1.0/24` through Tailscale. Check again if the machine moves or either home network changes | Any private range that doesn't overlap |

The steps use this layout:

| VM NIC | Bridge | OPNsense role | Subnet |
|---|---|---|---|
| net0 | `vmbr1` | LAN (management) | 10.10.1.0/24 |
| net1 | `vmbr0` | WAN (the site network) | DHCP from the site router |
| net2 | `vmbr10` | Servers | 10.10.10.0/24 |
| net3 | `vmbr20` | Clinic users | 10.10.20.0/24 |
| net4 | `vmbr30` | AI | 10.10.30.0/24 |
| net5 | `vmbr40` | Attacker | 10.10.40.0/24 |

The NIC order matters. OPNsense treats the first interface as LAN and the second as WAN by default, and LAN runs a DHCP server. If net0 were on `vmbr0`, a missed prompt would put a second DHCP server on the site network.

## 1. Create the bridges

In the Proxmox web interface: node `pve` → System → Network → Create → Linux Bridge. For each of `vmbr1`, `vmbr10`, `vmbr20`, `vmbr30`, `vmbr40`:

- Leave **Bridge ports** empty. That keeps the bridge off the physical network.
- Leave the address empty, except `vmbr1`: give it `10.10.1.2/24` with no gateway, so the host can reach the OPNsense web interface.
- Add a comment with the network name.

Then click **Apply Configuration**. An empty address field only skips IPv4. Linux can still give each bridge an IPv6 link-local address (`fe80::`), which a lab machine could use to reach the host without passing through the firewall. The lab uses only IPv4, so turn IPv6 off on the host, as the Proxmox guide describes. Put this in `/etc/sysctl.d/disable-ipv6.conf`:

```
net.ipv6.conf.all.disable_ipv6 = 1
net.ipv6.conf.default.disable_ipv6 = 1
```

Apply it with `sysctl --system`, then check that `ip -6 addr` prints nothing. Check again after a reboot and after the first VM starts. With that done, the host has no address on the other four bridges, so traffic between lab networks has to pass through the firewall.

## 2. Download and verify the installer

In the host shell:

```
cd /var/lib/vz/template/iso
base=https://pkg.opnsense.org/releases/26.7
wget $base/OPNsense-26.7-dvd-amd64.iso.bz2 $base/OPNsense-26.7-dvd-amd64.iso.sig \
     $base/OPNsense-26.7-checksums-amd64.sha256 $base/OPNsense-26.7.pub
openssl sha256 OPNsense-26.7-dvd-amd64.iso.bz2
grep dvd OPNsense-26.7-checksums-amd64.sha256
bunzip2 OPNsense-26.7-dvd-amd64.iso.bz2
openssl base64 -d -in OPNsense-26.7-dvd-amd64.iso.sig -out /tmp/image.sig
openssl dgst -sha256 -verify OPNsense-26.7.pub -signature /tmp/image.sig OPNsense-26.7-dvd-amd64.iso
```

The two hashes must match, and the last command must print `Verified OK`. Also compare the `.pub` file with the key in the 26.7 release announcement, because a tampered mirror would serve a matching fake key.

## 3. Create the VM

Click **Create VM** and set:

| Tab | Setting |
|---|---|
| General | Name `opnsense`, tick **Start at boot** |
| OS | The OPNsense ISO; guest type **Other** |
| System | Defaults (SeaBIOS), SCSI controller **VirtIO SCSI single**, tick **QEMU Agent** |
| Disks | 32 GB on `local-lvm`, tick **Discard** |
| CPU | 2 cores, type `host` |
| Memory | 4096 MB (the installer needs at least 3 GB) |
| Network | Bridge `vmbr1`, model **VirtIO**, untick **Firewall** |

Keep this disk on the internal drive, so the firewall still boots if an external drive is ever added and then unplugged.

Before starting the VM, go to Hardware → Add → Network Device and add net1 to net5 in the table's order, all VirtIO. Then in Options, set **Start/Shutdown order** to 1 so the firewall starts before every other VM.

## 4. Install

1. Start the VM and open its Console.
2. At the login prompt, log in as `installer` with password `opnsense`.
3. Pick the keymap, choose **ZFS**, then **stripe**, then the one disk, and confirm.
4. Set a strong root password when asked, then choose **Complete Install**.
5. After it reboots, remove the ISO under Hardware → CD/DVD Drive.

## 5. Assign interfaces at the console

Log in as `root` and use the console menu:

1. Option **1**, Assign interfaces: no VLANs, LAN = `vtnet0`, WAN = `vtnet1`. Skip the optional ones for now.
2. Option **2**, Set interface IP: LAN to `10.10.1.1/24`, with no DHCP server on it. Answer no to IPv6, including the WAN tracking question, whose default is yes. Answer no to reverting to HTTP. Answer yes to generating a new self-signed web GUI certificate, so it matches the new LAN address, and no to restoring web GUI access defaults, which a fresh install already has.

WAN should show an address from the site router.

## 6. First login and hardening

From a laptop, open a tunnel through the Proxmox host and browse to `https://localhost:8443`:

```
ssh -L 8443:10.10.1.1:443 root@<proxmox-host-address>
```

The login name is `root`. If the SSH command says the address is already in use, an earlier tunnel is still open: use that window, close it, or pick another local port such as 8444. The tunnel ends at the Proxmox host, so it survives OPNsense reboots.

1. Finish the setup wizard. On the LAN page, untick the DHCP server option: it is on by default and would turn DHCP back on. On the **Deployment type** page, leave every option unticked. **Automatic DHCP/DNS registration** needs the DHCP server, so with it ticked the wizard won't continue.
2. Interfaces → WAN and Interfaces → LAN: set the IPv6 configuration type to **None** on both. The lab uses only IPv4.
3. System → Firmware → Updates: update to the latest 26.7.x. The installer image is older than the current release. A patch notice such as "26.7.11" means an update is available, not installed; click Update and wait for the reboot. Status should then show the full patch version. Plugins refuse to install until this is done.
4. Interfaces → Settings: confirm all hardware offloading is disabled. In 26.7 the boxes read "Disable hardware checksum offload", "Disable hardware TCP segmentation offload", and "Disable hardware large receive offload"; all three must be ticked. OPNsense's documentation requires this on virtual machines.
5. System → Firmware → Plugins: tick the community plugins box and install `os-qemu-guest-agent`, so Proxmox can shut the VM down cleanly. Reboot OPNsense afterwards; the VM's Summary in Proxmox shows its addresses once the agent is running.

### If the root password is lost

Anyone at the console can reset it, which is why the console must stay reachable only from management.

1. Reboot the VM from Proxmox and watch its Console. At the boot menu, press **2** (Boot Single User), then Enter for `/bin/sh`.
2. Make the disk writable: `zfs set readonly=off zroot`, `mount -u /`, `zfs mount -a`. Run `zpool list` first if the pool might not be named `zroot`.
3. Run `/usr/local/sbin/opnsense-shell password`, set the new password, then `reboot`.

This was used once on 2026-12-09.

## 7. Add the lab networks

For each of `vtnet2` to `vtnet5`: Interfaces → Assignments → add it, then enable it, name it, and give it the `.1` address of its subnet (for example `10.10.10.1/24`).

New interfaces start with no rules, so everything arriving on them is blocked. Which networks may talk to each other is the next design step.

Set **IPv6 Configuration Type** to None on each, and check that the subnet dropdown says `24`; it defaults to `32`.

One rule is required from the start: on every lab interface, a block rule for the site network as destination goes above any allow rule. Create a Network(s) alias for the site network, such as `SITE1_HOME`, under Firewall → Aliases, so the range lives in OPNsense and not in this repo. In 26.7, rules are created on a single Firewall → Rules page with an interface selector: Action Block, Version IPv4+IPv6, Destination the alias, Log ticked. Without it, a lab machine with internet access, Kali included, can reach devices outside the lab, which breaks the first safety rule in [AGENTS.md](../../AGENTS.md).

Give the attacker network no internet access at all, because the same rule covers internet hosts. If Kali needs updates, allow it briefly, run no attack tools meanwhile, and remove the rule afterwards.

## 8. Save and prove it

1. Take a Proxmox snapshot of the VM.
2. Export the configuration from System → Configuration → Backups. It holds password hashes and keys, so it never goes into Git.
3. When the first test VM exists, record the evidence: it can't reach another lab network, the site router, another device on the site network, or the Proxmox host at `10.10.1.2`. It also gets no reply from the host over IPv6: `ping -6 ff02::1%<interface>`, which asks every IPv6 device on that bridge to answer, must show no reply from the host's bridge MAC address. From a machine on each lab network, also try a known machine on another lab network, the OPNsense WAN, and a site device over IPv6, and confirm that the only IPv6 address on the test machine is link-local. From the attacker network, also show that it can't reach the internet.

## Sources

- OPNsense manual: [installation](https://docs.opnsense.org/manual/install.html), [virtual installs](https://docs.opnsense.org/manual/virtuals.html), [hardware sizing](https://docs.opnsense.org/manual/hardware.html)
- Proxmox VE admin guide: [network configuration](https://pve.proxmox.com/pve-docs/chapter-sysadmin.html#sysadmin_network_configuration), [disabling IPv6 on the node](https://pve.proxmox.com/pve-docs/chapter-sysadmin.html#_disabling_ipv6_on_the_node), [virtual machines](https://pve.proxmox.com/pve-docs/chapter-qm.html)

The SSH tunnel and the `10.10.x` layout are this project's design, not from either manual.
