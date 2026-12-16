# Honeypot Cheerios

A shared cybersecurity lab by Emmanuel Jerez and Oscar Calderon. We build a small mock clinic, then defend it, attack it, and write up what we learn. Every AI feature runs on a local model, so lab data never leaves the lab.

## Project status

**As of 2026-12-15: behind schedule.** The plan puts this week in Week 5, but the work is still Week 1's. Proxmox VE is installed on the shared workstation, which moved to Site 1 on November 25. The OPNsense firewall VM is built, updated, and has all four lab interfaces configured with `SITE1_HOME` block rules. Both laptops reach the management network through Tailscale, and remote-access isolation passed from Site 2; the lab VM isolation tests haven't been run yet. The lab networks have no machines yet. The dates below have not been moved; Emmanuel and Oscar need to agree on new ones.

| | |
|---|---|
| **Phase** | Lab build (Week 1 work still open) |
| **Next checkpoint** | 0, Kickoff: was due Nov 15, not signed off. Checkpoint 1 was due Nov 29 |
| **Sessions** | Every Tuesday, plus one weekend day (Friday, Saturday, or Sunday, not picked yet) |
| **Repo** | Private, with access for Emmanuel and Oscar only; revisit before publishing in Week 12 |
| **Biggest risk** | The lab machine has 16 GB of RAM; the full lab needs about 25–40 GB |

### Checkpoint 0: 7 of 11 done

**Done**

- [x] Repo created, with agent rules, safety rules, and `.gitignore` for secrets
- [x] Twelve-week plan drafted ([docs/plan.md](docs/plan.md))
- [x] ADR 0001 (Proxmox VE) and ADR 0002 (local models only) written by Emmanuel
- [x] Lab machine inventoried: it has a GPU with 8 GB of video memory
- [x] Weekly sessions set: Tuesdays plus one weekend day
- [x] Repo visibility set: private
- [x] Oscar confirmed ADR 0001 and ADR 0002

**Still open**

- [ ] Pick the weekend session day
- [ ] Decide on a RAM upgrade and the lab budget
- [ ] Settle whether the machine's owner still needs to agree to erase the original two drives (neither was connected as of November 18)
- [ ] Both agree to the full plan

### Week 1 (Nov 16–22): lab build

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

**Still open**

- [ ] Create Oscar's own Proxmox Linux account (`sudo`) and add his SSH public key to Proxmox (Oscar), then grant Proxmox web GUI access (`@pam`) and disable SSH password authentication
- [ ] Lab VM isolation tests with a test VM ([runbook](docs/runbooks/opnsense-vm.md) step 8)
- [ ] Confirm the lab network layout chosen on December 8: bridges, the OPNsense web interface only on `vmbr1`, and `10.10.0.0/16`. Oscar chose it; Emmanuel still needs to agree
- [ ] Portal: SvelteKit skeleton and Synthea data (Emmanuel)

### Checkpoints

| # | Checkpoint | Date | Status |
|---|---|---|---|
| 0 | Kickoff | Nov 15, 2026 | 🔴 Overdue, 7 of 11 done |
| 1 | Lab baseline | Nov 29, 2026 | 🔴 Overdue |
| 2 | Foundations (projects 1–2) | Dec 20, 2026 | ⚪ Not started |
| 3 | Attack and identity (projects 3–4) | Jan 24, 2027 | ⚪ Not started |
| 4 | Agent and resilience (projects 5–6) | Feb 14, 2027 | ⚪ Not started |
| 5 | Published | Feb 21, 2027 | ⚪ Not started |

What each checkpoint requires is in [docs/plan.md](docs/plan.md#checkpoints).

## Timeline

A detailed, interactive Gantt chart with every task and owner is in [docs/schedule.html](docs/schedule.html). Both charts show the original dates, which have slipped, and the HTML chart counts checkpoints as passed by date, not by sign-off. GitHub shows HTML files as source code, so download the file and open it in a browser. The overview:

```mermaid
gantt
    title Honeypot Cheerios, November 2026 to February 2027
    dateFormat YYYY-MM-DD
    axisFormat %b %d
    todayMarker on

    section Setup
    Kickoff (Week 0)                    :active, w0, 2026-11-10, 2026-11-16
    Lab build (Weeks 1–2)               :lab, 2026-11-16, 2026-11-30

    section Projects
    1 Vulnerability management          :p1, 2026-11-30, 2026-12-21
    2 Logging and detection             :p2, 2026-11-30, 2026-12-21
    Holiday break                       :done, brk, 2026-12-21, 2027-01-04
    3 Purple team                       :p3, 2027-01-04, 2027-01-18
    4 Identity and access               :p4, 2027-01-11, 2027-01-25
    5 AI helpdesk agent                 :p5, 2027-01-25, 2027-02-08
    6 HIPAA and ransomware tabletop     :p6, 2027-02-01, 2027-02-15
    Publish write-ups                   :pub, 2027-02-15, 2027-02-22

    section Checkpoints
    0 Kickoff                           :milestone, 2026-11-15, 0d
    1 Lab baseline                      :milestone, 2026-11-29, 0d
    2 Foundations                       :milestone, 2026-12-20, 0d
    3 Attack and identity               :milestone, 2027-01-24, 0d
    4 Agent and resilience              :milestone, 2027-02-14, 0d
    5 Published                         :milestone, 2027-02-21, 0d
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
| RAM | 16 GB, with 2 of 4 slots free | ❌ Needs 32–64 GB to run the whole lab at once |
| Storage | One 256 GB NVMe SSD: about 141 GB for VM disks and 59 GB free for ISO images and backups | ⚠️ Tight for the whole lab. The 1 TB NVMe and 500 GB USB SSD from the first inventory are not connected |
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
