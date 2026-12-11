# Project plan

As of 2026-11-10; portal, checks, and open questions updated 2026-12-01; firewall, remote access, and the move to Site 1 updated 2026-12-02; open questions updated 2026-12-09. This is a proposal until Emmanuel and Oscar both agree to it. Dates assume kickoff this week and Week 1 starting Monday, November 16, 2026. If the start moves, shift every date by the same amount.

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

Weekly rhythm: a two-hour build session every Tuesday, a second session on the weekend (Friday, Saturday, or Sunday, day not fixed yet), and a short written update in the repo. From Week 3, add a one-hour teaching swap.

| Week | Dates | Oscar | Emmanuel | Together |
|---|---|---|---|---|
| 0 Kickoff | Nov 10–15 | Review the plan; confirm time and hardware | Share the plan; set up this repo | Pick the session day; decide public or private; confirm the GPU. **Checkpoint 0** |
| 1 Lab | Nov 16–22 | Install Proxmox; isolated networks; firewall VM. Start Security+ | Local checks with gitleaks and Semgrep, and, once there is code to check, Bandit and mypy; dependency audits (pip-audit, `pnpm audit`, Trivy) at deploy and weekly; portal skeleton (Django, then SvelteKit) with Synthea data. Start PortSwigger | First build session |
| 2 Lab (Thanksgiving, light) | Nov 23–29 | Domain controller, one Windows client, Entra ID tenant; GPU passthrough | Juice Shop; Terraform/Ansible; model server behind a login proxy; test two or three models and pick one | Install Wazuh and Nessus; save a clean snapshot. **Checkpoint 1** |
| 3 Projects 1–2 | Nov 30–Dec 6 | Wazuh agents and firewall logs; first credentialed Nessus scan, including the model server | Wazuh agent on portal and model server; one findings format; Django security event logging | Teaching: networking from Oscar |
| 4 Projects 1–2 | Dec 7–13 | Patch from the scan; fix deadlines by severity | Findings dashboard imports Nessus and local scan results; local model explains each finding | Teaching: Python scripting from Emmanuel |
| 5 Projects 1–2 | Dec 14–20 | Three to five ATT&CK-mapped detection rules; rescan | Slack alerts with local-model triage notes; dashboard shows fixed and open | Draft write-ups 1 and 2. **Checkpoint 2** |
| Break | Dec 21–Jan 3 | Optional Security+ study | Optional PortSwigger labs | No sessions |
| 6 Project 3 | Jan 4–10 | Harden Active Directory, then attack it | Attack the portal, Juice Shop, and model API | Check which attacks Wazuh caught |
| 7 Projects 3–4 | Jan 11–17 | Fix AD findings; joiner/mover/leaver process | Fix portal and model-server findings; detections for missed attacks | Draft write-up 3 |
| 8 Project 4 | Jan 18–24 | Conditional access and MFA. Target: sit Security+ | Graph report; portal login through Entra ID | Draft write-up 4. **Checkpoint 3** |
| 9 Project 5 | Jan 25–31 | Agent permission policy | Build the helpdesk agent on the local model | Review the agent's first runs |
| 10 Projects 5–6 | Feb 1–7 | HIPAA risk assessment, covering the AI system | Red-team the agent | Draft write-up 5 |
| 11 Project 6 | Feb 8–14 | Backup restore test | Threat model, deploy check, ASVS review | Ransomware tabletop; draft write-up 6. **Checkpoint 4** |
| 12 Publish | Feb 15–21 | Review own write-up credits | Same | Finish six write-ups; clean the repo; propose a talk to OWASP Los Angeles or ISSA Inland Empire. **Checkpoint 5** |

## Checkpoints

| Checkpoint | Date | Done when |
|---|---|---|
| 0 Kickoff | Nov 15 | Both agree on scope, weekly time, hardware and GPU, and public or private |
| 1 Lab baseline | Nov 29 | All machines on isolated networks; `scripts/check.sh` passes on `main`; model server answers only through the proxy; clean snapshot saved |
| 2 Foundations | Dec 20 | A rescan shows fixes; a test alert reaches Slack with a triage note; write-ups 1–2 drafted |
| 3 Attack and identity | Jan 24 | Purple-team findings fixed or tracked; identity report runs; write-ups 3–4 drafted |
| 4 Agent and resilience | Feb 14 | Agent red-team report done; backup restored; tabletop run; write-ups 5–6 drafted |
| 5 Published | Feb 21 | Write-ups and repo in their agreed public or private state |

If a phase slips, move later weeks back instead of skipping a checkpoint. More than two weeks behind: shrink project 6 to the threat model and backup test, and run the tabletop after Week 12.

## Open questions

Which weekend day is the second session, how to shift the schedule (Checkpoint 1 was due November 29 and has no recorded sign-off), a RAM upgrade and lab budget (the workstation has 16 GB; the full lab needs about 25–40 GB), whether the workstation owner still needs to agree to erase its original two drives (neither was connected as of November 18), Oscar's confirmation of ADR 0004 (local checks), Emmanuel's confirmation of the lab network layout Oscar chose on 2026-12-08 (one bridge per network, the OPNsense web interface only on the management bridge, and `10.10.0.0/16`, [runbook](runbooks/opnsense-vm.md)), whether Site 1 has a public IPv4 address (needed before remote access moves to OpenVPN, [ADR 0006](adr/0006-remote-access.md)), and the next BSides LA date.

Decided 2026-11-10: the repo stays private, with access for Emmanuel and Oscar only. Revisit before publishing in Week 12.

Decided 2026-12-02: OPNsense is the lab firewall ([ADR 0005](adr/0005-opnsense-firewall.md)), and remote access uses Tailscale on OPNsense first, then OpenVPN with TOTP ([ADR 0006](adr/0006-remote-access.md)).
