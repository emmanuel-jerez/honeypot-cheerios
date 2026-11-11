# Honeypot Cheerios

A shared cybersecurity lab by Emmanuel Jerez and Oscar Calderon. We build a small mock clinic, then defend it, attack it, and write up what we learn. Every AI feature runs on a local model, so lab data never leaves the lab.

## Project status

**As of 2026-11-10: Week 0, kickoff.** Nothing is built yet. The plan, the first two decision records, and the hardware check are done. Checkpoint 0 is due **Saturday, November 15**, and Week 1 starts on **Monday, November 16**.

| | |
|---|---|
| **Phase** | Week 0 of 12: kickoff and agreement |
| **Next checkpoint** | 0, Kickoff, on Nov 15: both agree on scope, weekly time, hardware, and repo visibility |
| **Sessions** | Every Tuesday, plus one weekend day (Friday, Saturday, or Sunday, not picked yet) |
| **Repo** | Private, with access for Emmanuel and Oscar only; revisit before publishing in Week 12 |
| **Biggest risk** | The lab machine has 16 GB of RAM; the full lab needs about 25–40 GB |

### Checkpoint 0: 6 of 11 done

**Done**

- [x] Repo created, with agent rules, safety rules, and `.gitignore` for secrets
- [x] Twelve-week plan drafted ([docs/plan.md](docs/plan.md))
- [x] ADR 0001 (Proxmox VE) and ADR 0002 (local models only) written by Emmanuel
- [x] Lab machine inventoried: it has a GPU with 8 GB of video memory
- [x] Weekly sessions set: Tuesdays plus one weekend day
- [x] Repo visibility set: private

**Still open**

- [ ] Oscar reads and confirms ADR 0001 and ADR 0002
- [ ] Pick the weekend session day
- [ ] Decide on a RAM upgrade and the lab budget
- [ ] The machine's owner agrees to erase both drives for Proxmox
- [ ] Both agree to the full plan

### Checkpoints

| # | Checkpoint | Date | Status |
|---|---|---|---|
| 0 | Kickoff | Nov 15, 2026 | 🟡 In progress |
| 1 | Lab baseline | Nov 29, 2026 | ⚪ Not started |
| 2 | Foundations (projects 1–2) | Dec 20, 2026 | ⚪ Not started |
| 3 | Attack and identity (projects 3–4) | Jan 24, 2027 | ⚪ Not started |
| 4 | Agent and resilience (projects 5–6) | Feb 14, 2027 | ⚪ Not started |
| 5 | Published | Feb 21, 2027 | ⚪ Not started |

What each checkpoint requires is in [docs/plan.md](docs/plan.md#checkpoints).

## Timeline

A detailed, interactive Gantt chart with every task and owner is in [docs/schedule.html](docs/schedule.html). GitHub shows HTML files as source code, so download the file and open it in a browser. The overview:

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

One shared workstation runs Proxmox VE ([ADR 0001](docs/adr/0001-proxmox-ve-hypervisor.md)) and hosts every machine on separate virtual networks. The attacker network can reach targets only through the firewall, and the model server sits on its own network behind a login proxy.

```mermaid
flowchart LR
    laptops["Our laptops"] --> mgmt

    subgraph host["Proxmox VE on the shared workstation"]
        fw{{"Firewall<br/>(OPNsense or FortiGate)"}}
        mgmt["Management<br/>Proxmox web UI"]
        subgraph servers["Servers"]
            dc["AD domain controller"]
            portal["Django patient portal<br/>+ Postgres"]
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

| Part | What it has | Enough? |
|---|---|---|
| CPU | AMD Ryzen 7 3700X, 8 cores / 16 threads | ✅ Yes |
| GPU | NVIDIA RTX 3070, 8 GB video memory | ✅ For models up to about 8 billion parameters |
| RAM | 16 GB, with 2 of 4 slots free | ❌ Needs 32–64 GB to run the whole lab at once |
| Storage | 1 TB NVMe, plus a 500 GB USB SSD | ✅ The USB SSD can hold backups |
| Network | Wired gigabit port (currently unused) | ⚠️ Needs a cable; Proxmox can't bridge over Wi-Fi |

## Who does what

| | Oscar | Emmanuel |
|---|---|---|
| Background | IT systems administration: networks, firewalls, Active Directory, Microsoft 365/Entra, healthcare compliance | Full-stack software engineering, now in Python and Django |
| In the lab | Proxmox host, networks, firewall, Active Directory, Entra ID, Windows clients, GPU for the model server | Django patient portal, OWASP Juice Shop, infrastructure as code, model server and its login proxy |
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

Lab code, detection rules, the portal, and write-ups will be added as the projects start.

## Ground rules

Lab only, synthetic data only, no secrets in Git, and the model server is never exposed. Details are in [AGENTS.md](AGENTS.md#safety-rules-never-break-these).
