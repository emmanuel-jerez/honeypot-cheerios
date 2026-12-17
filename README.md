# Honeypot Cheerios

A shared cybersecurity lab by Emmanuel Jerez and Oscar Calderon. We build a small mock clinic, then defend it, attack it, and write up what we learn. Every AI feature runs on a local model, so lab data never leaves the lab.

## Project status

**As of 2026-12-16: on the shifted schedule (Option A).** Week 1 is wrapping up this week (Dec 14–20) before the Dec 21–Jan 3 holiday break, with Week 2 starting January 4 and publishing on March 21, 2027. Proxmox VE is installed on the shared workstation, which moved to Site 1 on November 25 and has been upgraded to 32 GB of RAM. The OPNsense firewall VM is built, updated, and has all four lab interfaces configured with `SITE1_HOME` block rules. Both laptops reach the management network through Tailscale, remote-access isolation passed from Site 2, and lab VM isolation tests passed across all four lab networks over IPv4 and IPv6. The lab networks have no permanent machines yet.

| | |
|---|---|
| **Phase** | Lab build (Week 1 wrap-up, Dec 14–20) |
| **Next checkpoint** | 0, Kickoff: Dec 20, 2026 (9 of 10 done). Checkpoint 1: Jan 10, 2027 |
| **Sessions** | Every Tuesday and Wednesday, 2-hour sessions around 3:30–4:30 PM |
| **Repo** | Private, with access for Emmanuel and Oscar only; revisit before publishing in Week 12 |
| **Biggest risk** | Storage is tight on the current 256 GB NVMe until the internal 500 GB SATA SSD is installed |

### Checkpoint 0: 9 of 10 done

**Done**

- [x] Repo created, with agent rules, safety rules, and `.gitignore` for secrets
- [x] Twelve-week plan drafted ([docs/plan.md](docs/plan.md))
- [x] ADR 0001 (Proxmox VE) and ADR 0002 (local models only) written by Emmanuel
- [x] Lab machine inventoried: it has a GPU with 8 GB of video memory
- [x] Weekly sessions set: Tuesdays and Wednesdays, 2-hour sessions around 3:30–4:30 PM
- [x] Repo visibility set: private
- [x] Oscar confirmed ADR 0001 and ADR 0002
- [x] RAM upgraded to 32 GB; storage plan set (internal 500 GB SATA SSD for VMs, plus an external drive for ISOs/backups)
- [x] Original two drives settled: no additional drives are being wiped

**Still open**

- [ ] Both agree to the full shifted plan

### Week 1 (Nov 16–Dec 20): lab build

**Done**

- [x] Proxmox VE 9.2 installed on a 256 GB NVMe SSD and fully updated on November 18 (Emmanuel and Oscar). The first drive was faulty; the install succeeded on its replacement
- [x] Host connected by cable to its site network, with an address from DHCP. It moved to Site 1 on November 25
- [x] Firewall and remote access decided on December 2 (Emmanuel and Oscar): OPNsense as the firewall ([ADR 0005](docs/adr/0005-opnsense-firewall.md)), and Tailscale on OPNsense for reaching the management network from Site 2, moving to OpenVPN with two-factor login later ([ADR 0006](docs/adr/0006-remote-access.md))
- [x] Package updates switched from the enterprise repository to the no-subscription repository. Proxmox VE is free to run without a subscription, but a new install points at the enterprise repository, which needs a paid key, so updates fail until this is changed. The no-subscription packages get less testing, which is fine for a lab
- [x] Portal backend skeleton: Django 6.1 and Ninja on Python 3.15, Postgres 18, login required by default (Emmanuel). See [portal/backend](portal/backend/README.md)
- [x] Local checks and Git hooks, with gitleaks and Semgrep (Emmanuel). Each clone runs `scripts/setup.sh` once. Oscar confirmed [ADR 0004](docs/adr/0004-local-checks.md) on December 15 and set up the hooks and checks on his workstation (Ubuntu 26.04 via WSL 2 with Docker Engine)
- [x] Lab bridges created and IPv6 turned off on the host, December 8 (Oscar) ([runbook](docs/runbooks/opnsense-vm.md) step 1)
- [x] OPNsense VM built, updated to 26.7.11, and hardened, December 8–9 (Oscar) ([runbook](docs/runbooks/opnsense-vm.md) steps 2–6)
- [x] Tailscale on OPNsense set up, December 9 (Oscar; each of us joined our own laptop): grants policy, device approval, only the management network routed, its own interface and rules, and both laptops connected ([runbook](docs/runbooks/tailscale-remote-access.md) steps 1–3)
- [x] MFA confirmed on both Tailscale sign-in accounts: Oscar's on December 10, Emmanuel's on December 15
- [x] `SITE1_HOME` alias and home-network block rules added on all four lab interfaces (`SERVERS`, `CLINIC`, `AI`, `ATTACKER`), with `/24` masks and IPv6 `None` verified, December 15 (Oscar) ([runbook](docs/runbooks/opnsense-vm.md) step 7). Fresh Proxmox snapshot and encrypted OPNsense config backup saved
- [x] Remote access isolation tests passed from Site 2 on Emmanuel's laptop, December 15 (Emmanuel ran the tests from Site 2; Oscar monitored OPNsense and Tailscale at Site 1) ([runbook](docs/runbooks/tailscale-remote-access.md) step 4)
- [x] Separate Proxmox host Linux account (`emmanuel`, with `sudo`) created with Emmanuel's Mac SSH public key, December 15 (Oscar installed `sudo`, created the account, and added the key; Emmanuel verified SSH login over Tailscale from Site 2 and updated his password). Proxmox web GUI access (`emmanuel@pam`) and disabling SSH password authentication are still pending
- [x] Lab network layout confirmed by Emmanuel, December 15: one bridge per network, the OPNsense web interface only on `vmbr1`, and `10.10.0.0/16` (chosen by Oscar on December 8)
- [x] Lab VM isolation tests passed across all four lab bridges (`vmbr10`, `vmbr20`, `vmbr30`, `vmbr40`) over IPv4 and IPv6 using a throwaway Alpine Linux test VM, December 16 (Oscar) ([runbook](docs/runbooks/opnsense-vm.md) step 8)

**Still open**

- [ ] Create Oscar's own Proxmox Linux account (`sudo`) and add his SSH public key to Proxmox (Oscar), then grant Proxmox web GUI access (`@pam`) and disable SSH password authentication
- [ ] Back up the Proxmox VE host configuration and keep an off-host backup for it (Oscar)
- [ ] Get and install an internal 500 GB SATA SSD for the server's VM disks (Oscar)
- [ ] Portal: SvelteKit skeleton and Synthea data (Emmanuel)

### Checkpoints

| # | Checkpoint | Date | Status |
|---|---|---|---|
| 0 | Kickoff | Dec 20, 2026 | 🟡 In progress, 9 of 10 done |
| 1 | Lab baseline | Jan 10, 2027 | ⚪ Not started |
| 2 | Foundations (projects 1–2) | Jan 31, 2027 | ⚪ Not started |
| 3 | Attack and identity (projects 3–4) | Feb 21, 2027 | ⚪ Not started |
| 4 | Agent and resilience (projects 5–6) | Mar 14, 2027 | ⚪ Not started |
| 5 | Published | Mar 21, 2027 | ⚪ Not started |

What each checkpoint requires is in [docs/plan.md](docs/plan.md#checkpoints).

## Timeline

A detailed, interactive Gantt chart with every task and owner is in [docs/schedule.html](docs/schedule.html). Both charts show the shifted schedule (Option A, updated December 15), and the HTML chart counts checkpoints as passed by date, not by sign-off. GitHub shows HTML files as source code, so download the file and open it in a browser. The overview:

```mermaid
gantt
    title Honeypot Cheerios, November 2026 to March 2027
    dateFormat YYYY-MM-DD
    axisFormat %b %d
    todayMarker on

    section Setup
    Kickoff & Week 1 lab build          :active, w1, 2026-11-10, 2026-12-21
    Holiday break                       :done, brk, 2026-12-21, 2027-01-04
    Lab build (Week 2)                  :lab, 2027-01-04, 2027-01-11

    section Projects
    1 Vulnerability management          :p1, 2027-01-11, 2027-02-01
    2 Logging and detection             :p2, 2027-01-11, 2027-02-01
    3 Purple team                       :p3, 2027-02-01, 2027-02-15
    4 Identity and access               :p4, 2027-02-08, 2027-02-22
    5 AI helpdesk agent                 :p5, 2027-02-22, 2027-03-08
    6 HIPAA and ransomware tabletop     :p6, 2027-03-01, 2027-03-15
    Publish write-ups                   :pub, 2027-03-15, 2027-03-22

    section Checkpoints
    0 Kickoff                           :milestone, 2026-12-20, 0d
    1 Lab baseline                      :milestone, 2027-01-10, 0d
    2 Foundations                       :milestone, 2027-01-31, 0d
    3 Attack and identity               :milestone, 2027-02-21, 0d
    4 Agent and resilience              :milestone, 2027-03-14, 0d
    5 Published                         :milestone, 2027-03-21, 0d
```

## The lab

One shared workstation runs Proxmox VE ([ADR 0001](docs/adr/0001-proxmox-ve-hypervisor.md)) and hosts every machine on separate virtual networks. The workstation is at Site 1. Our laptops reach only the management network, from either site, through Tailscale on the OPNsense firewall ([ADR 0006](docs/adr/0006-remote-access.md)). The attacker network can reach targets only through the firewall, and the model server sits on its own network behind a login proxy.

```mermaid
flowchart LR
    laptops["Our laptops<br/>(Site 1 or Site 2)"] -- "Tailscale, with MFA" --> fw

    subgraph host["Proxmox VE on the shared workstation at Site 1"]
        fw{{"Firewall<br/>(OPNsense)"}}
        mgmt["Management<br/>Proxmox and OPNsense web UIs"]
        fw --- mgmt
        subgraph servers["Servers"]
            dc["AD domain controller"]
            portal["Patient portal: Django Ninja API<br/>+ static SvelteKit + Postgres"]
            wazuh["Wazuh manager"]
        end
        subgraph clinic["Clinic users"]
            win["Windows clients"]
        end
        subgraph ai["AI"]
            proxy["Login proxy"] --> llm["Local model server"]
        end
        subgraph attacker["Attacker"]
            kali["Kali"]
            juice["OWASP Juice Shop"]
        end
        fw --- servers
        fw --- clinic
        fw --- ai
        fw --- attacker
    end
```

### Lab hardware

Part models are in [docs/hardware/lab-workstation.md](docs/hardware/lab-workstation.md).

| Part | What it has | Enough? |
|---|---|---|
| CPU | AMD Ryzen 7 3700X, 8 cores / 16 threads | ✅ Yes |
| GPU | NVIDIA RTX 3070, 8 GB video memory | ✅ For models up to about 8 billion parameters |
| RAM | 32 GB | ✅ Enough for the full lab |
| Storage | One 256 GB NVMe SSD (~141 GB for VM disks, ~59 GB free for ISOs/backups). Adding an internal 500 GB SATA SSD for all VMs, plus an external drive for additional storage (ISOs/backups) | ⚠️ Tight until the 500 GB SATA SSD is installed. No original drives are being wiped |
| Network | Wired gigabit port, connected at 1 Gbit/s | ✅ Yes. Wi-Fi is off; Proxmox can't bridge over it |

## Who does what

| | Oscar | Emmanuel |
|---|---|---|
| Background | IT systems administration: networks, firewalls, Active Directory, Microsoft 365/Entra, healthcare compliance | Full-stack software engineering, now in Python and Django |
| In the lab | Proxmox host, networks, firewall, Active Directory, Entra ID, Windows clients, GPU for the model server | Patient portal ([Django and SvelteKit](docs/adr/0003-portal-architecture.md)), OWASP Juice Shop, infrastructure as code, model server and its login proxy |
| Together | Wazuh (logging and detection), Nessus (scanning), weekly build sessions | |

## Projects

| # | Project | Weeks | Oscar leads | Emmanuel leads |
|---|---|---|---|---|
| 1 | Vulnerability management | 3–5 | Nessus scans, patching, fix deadlines | Code and dependency scanning; findings dashboard |
| 2 | Logging and detection | 3–5 | Firewall and Windows logs; ATT&CK detection rules | Portal security events; Slack alerts with model triage notes |
| 3 | Purple team | 6–7 | Harden, then attack Active Directory | Attack the portal, Juice Shop, and model API |
| 4 | Identity and access | 7–8 | Joiner/mover/leaver, conditional access, MFA | Microsoft Graph report; portal login through Entra ID |
| 5 | AI helpdesk agent | 9–10 | Policy for what the agent may do | Build the agent on the local model, then red-team it |
| 6 | HIPAA and ransomware tabletop | 10–11 | HIPAA risk assessment; backup restore test | Threat model, deploy check, OWASP ASVS review |

## Repository layout

| Path | Contents |
|---|---|
| [AGENTS.md](AGENTS.md) | Rules for AI agents, including the lab safety rules |
| [docs/plan.md](docs/plan.md) | Plan, owners, schedule, checkpoints |
| [docs/schedule.html](docs/schedule.html) | Interactive Gantt chart of the plan |
| [docs/adr/](docs/adr/README.md) | Decision records |
| [docs/hardware/](docs/hardware/lab-workstation.md) | Lab machine parts, without identifiers |
| [portal/backend/](portal/backend/README.md) | The portal's Django API |
| [scripts/](scripts/) and [.githooks/](.githooks/) | The local checks: `setup.sh` once per clone, then `check.sh`; the hooks run them ([ADR 0004](docs/adr/0004-local-checks.md)) |
| [docs/runbooks/](docs/runbooks/opnsense-vm.md) | Step-by-step build instructions: the OPNsense firewall VM, then remote access through Tailscale |

Lab code, detection rules, the portal, and write-ups will be added as the projects start.

## Ground rules

Lab only, synthetic data only, no secrets in Git, and the model server is never exposed. Details are in [AGENTS.md](AGENTS.md#safety-rules-never-break-these).
