# Project plan

As of 2026-11-10; portal, checks, and open questions updated 2026-12-01; firewall, remote access, and the move to Site 1 updated 2026-12-02; open questions updated 2026-12-09; schedule shifted (Option A), sessions, and hardware updated 2026-12-15. This is a proposal until Emmanuel and Oscar both agree to it. Dates keep the Dec 21–Jan 3 holiday break and shift Week 2 through Week 12 to Jan 4–Mar 21, 2027.

This file is the project's source for the plan from here on.

## The lab: a small clinic

All projects run in one lab on a shared workstation running Proxmox VE ([ADR 0001](adr/0001-proxmox-ve-hypervisor.md)). Since November 25, 2026, the workstation has been at Site 1; Emmanuel works from Site 2.

| Network | What's on it |
|---|---|
| Management | Proxmox and OPNsense web interfaces. Reachable only from our laptops, from either site, through Tailscale on OPNsense ([ADR 0006](adr/0006-remote-access.md)); never the open internet |
| Servers | Active Directory domain controller, patient portal (Django Ninja and SvelteKit), Postgres, Wazuh manager |
| Clinic users | Windows clients |
| AI | Local model server and its authenticating proxy |
| Attacker | Kali or similar, plus OWASP Juice Shop as a deliberately vulnerable target |

- **Oscar:** Proxmox host and networks, firewall (OPNsense VM, [ADR 0005](adr/0005-opnsense-firewall.md)) and remote access, Active Directory, Entra ID tenant, Windows clients, GPU passthrough.
- **Emmanuel:** patient portal (Django Ninja API, static SvelteKit front end, [ADR 0003](adr/0003-portal-architecture.md)) with Synthea data, Juice Shop, Terraform/Ansible, model server and proxy.
- **Together:** Wazuh and Nessus Essentials.

## Local models

Every AI feature runs on an open-weight model hosted in the lab, never a cloud API ([ADR 0002](adr/0002-local-models-only.md)).

| Area | Oscar | Emmanuel |
|---|---|---|
| Model server | GPU passthrough; its own network; firewall rules so only the portal, agent, and Wazuh can reach it | Install the server; authenticating proxy in front of its API; approved-model list with SHA-256 hashes |
| Uses | Summaries of his detection alerts | Alert triage notes (project 2), finding explanations (project 1), the helpdesk agent (project 5) |
| Security work | Scan the model server; log who calls it | Attack the model API in the purple team; red-team the agent |

Week 2 picks the model: test two or three open-weight models on our own tool-calling tasks. In November 2026 reviews, Qwen3 and Gemma models were the most common recommendations, but those reviews disagree, so our test decides.

**GPU (confirmed 2026-11-10):** the shared workstation has an NVIDIA RTX 3070 with 8 GB of video memory. That fits models of about 7–8 billion parameters at 4-bit precision, so the Week 2 test compares small models only.

## Projects

| # | Project | Oscar leads | Emmanuel leads |
|---|---|---|---|
| 1 | Vulnerability management | Scheduled Nessus scans, patching, fix deadlines | Code and dependency scanning (Bandit, Semgrep, pip-audit, `pnpm audit`, Trivy); Django dashboard merging all findings |
| 2 | Logging and detection | Firewall and Windows logs into Wazuh; detection rules mapped to MITRE ATT&CK | Django security events into Wazuh; Slack alerts with local-model triage notes |
| 3 | Purple team | Defends, then attacks Active Directory (BloodHound, password spraying) | Attacks the portal, Juice Shop, and model API (Burp/ZAP, OWASP Top 10); writes fixes and detections |
| 4 | Identity and access | Joiner/mover/leaver process, conditional access, MFA | Python Microsoft Graph report (stale accounts, MFA gaps, admin roles); portal login through Entra ID |
| 5 | AI helpdesk agent | Policy for what the agent may do | Builds the agent in Python on the local model; red-teams it (OWASP LLM and Agentic Top 10) |
| 6 | HIPAA and ransomware tabletop | HIPAA risk assessment (HHS SRA tool, NIST CSF 2.0); backup restore test | STRIDE threat model; `manage.py check --deploy`; OWASP ASVS review; runs the incident timeline |

## Order of operations

1. Agree before buying or building: scope, weekly time, hardware and GPU, public or private.
2. Isolate the network before any machine joins it.
3. Turn on secret scanning and the local checks ([ADR 0004](adr/0004-local-checks.md)) before the first line of portal code.
4. Put the model server behind a login from the start.
5. Collect logs before scanning or attacking, so every later project leaves evidence.
6. Find weaknesses (project 1) before attacking them (project 3).
7. Set up identity (project 4) before the AI agent (project 5). The agent's permissions are identity permissions.
8. Run the tabletop (project 6) last, because it exercises the whole lab.
9. Draft each write-up when its project ends. Publish all six in Week 12.

## Week by week

Weekly rhythm: two-hour build sessions every Tuesday and Wednesday (typically around 3:30–4:30 PM), plus a short written update in the repo. From Week 3, add a one-hour teaching swap.

| Week | Dates | Oscar | Emmanuel | Together |
|---|---|---|---|---|
| 0–1 Kickoff & Lab | Nov 10–Dec 20 | Install Proxmox; isolated networks; firewall VM; install 500 GB SATA SSD for VMs. Start Security+ | Local checks with gitleaks and Semgrep, and, once there is code to check, Bandit and mypy; dependency audits (pip-audit, `pnpm audit`, Trivy) at deploy and weekly; portal skeleton (Django, then SvelteKit) with Synthea data. Start PortSwigger | Confirm scope, hardware, and shifted schedule. **Checkpoint 0 (Dec 20)** |
| Break | Dec 21–Jan 3 | Optional Security+ study | Optional PortSwigger labs | No sessions |
| 2 Lab | Jan 4–10 | Domain controller, one Windows client, Entra ID tenant; GPU passthrough | Juice Shop; Terraform/Ansible; model server behind a login proxy; test two or three models and pick one | Install Wazuh and Nessus; save a clean snapshot. **Checkpoint 1 (Jan 10)** |
| 3 Projects 1–2 | Jan 11–17 | Wazuh agents and firewall logs; first credentialed Nessus scan, including the model server | Wazuh agent on portal and model server; one findings format; Django security event logging | Teaching: networking from Oscar |
| 4 Projects 1–2 | Jan 18–24 | Patch from the scan; fix deadlines by severity | Findings dashboard imports Nessus and local scan results; local model explains each finding | Teaching: Python scripting from Emmanuel |
| 5 Projects 1–2 | Jan 25–31 | Three to five ATT&CK-mapped detection rules; rescan | Slack alerts with local-model triage notes; dashboard shows fixed and open | Draft write-ups 1 and 2. **Checkpoint 2 (Jan 31)** |
| 6 Project 3 | Feb 1–7 | Harden Active Directory, then attack it | Attack the portal, Juice Shop, and model API | Check which attacks Wazuh caught |
| 7 Projects 3–4 | Feb 8–14 | Fix AD findings; joiner/mover/leaver process | Fix portal and model-server findings; detections for missed attacks | Draft write-up 3 |
| 8 Project 4 | Feb 15–21 | Conditional access and MFA. Target: sit Security+ | Graph report; portal login through Entra ID | Draft write-up 4. **Checkpoint 3 (Feb 21)** |
| 9 Project 5 | Feb 22–28 | Agent permission policy | Build the helpdesk agent on the local model | Review the agent's first runs |
| 10 Projects 5–6 | Mar 1–7 | HIPAA risk assessment, covering the AI system | Red-team the agent | Draft write-up 5 |
| 11 Project 6 | Mar 8–14 | Backup restore test | Threat model, deploy check, ASVS review | Ransomware tabletop; draft write-up 6. **Checkpoint 4 (Mar 14)** |
| 12 Publish | Mar 15–21 | Review own write-up credits | Same | Finish six write-ups; clean the repo; propose a talk to OWASP Los Angeles or ISSA Inland Empire. **Checkpoint 5 (Mar 21)** |

## Checkpoints

| Checkpoint | Date | Done when |
|---|---|---|
| 0 Kickoff | Dec 20 | Both agree on scope, weekly time, hardware and GPU, and public or private |
| 1 Lab baseline | Jan 10 | All machines on isolated networks; `scripts/check.sh` passes on `main`; model server answers only through the proxy; clean snapshot saved |
| 2 Foundations | Jan 31 | A rescan shows fixes; a test alert reaches Slack with a triage note; write-ups 1–2 drafted |
| 3 Attack and identity | Feb 21 | Purple-team findings fixed or tracked; identity report runs; write-ups 3–4 drafted |
| 4 Agent and resilience | Mar 14 | Agent red-team report done; backup restored; tabletop run; write-ups 5–6 drafted |
| 5 Published | Mar 21 | Write-ups and repo in their agreed public or private state |

If a phase slips, move later weeks back instead of skipping a checkpoint. More than two weeks behind: shrink project 6 to the threat model and backup test, and run the tabletop after Week 12.

## Open questions

Emmanuel's confirmation of the lab network layout Oscar chose on 2026-12-08 (one bridge per network, the OPNsense web interface only on the management bridge, and `10.10.0.0/16`, [runbook](runbooks/opnsense-vm.md)), both agreeing on the shifted schedule (Option A, drafted 2026-12-15), whether Site 1 has a public IPv4 address (needed before remote access moves to OpenVPN, [ADR 0006](adr/0006-remote-access.md)), and the next BSides LA date.

Decided 2026-11-10: the repo stays private, with access for Emmanuel and Oscar only. Revisit before publishing in Week 12.

Decided 2026-12-02: OPNsense is the lab firewall ([ADR 0005](adr/0005-opnsense-firewall.md)), and remote access uses Tailscale on OPNsense first, then OpenVPN with TOTP ([ADR 0006](adr/0006-remote-access.md)).

Decided 2026-12-15: weekly sessions are Tuesdays and Wednesdays (2 hours, typically around 3:30–4:30 PM); workstation upgraded to 32 GB RAM; adding an internal 500 GB SATA SSD for all VMs plus an external drive for ISOs/backups; no original drives are being wiped.
