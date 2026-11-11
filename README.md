# Honeypot Cheerios

A shared cybersecurity lab by Emmanuel Jerez and Oscar Calderon. We build a small mock clinic, then defend it, attack it, and write up what we learn. Every AI feature runs on a local model, so lab data never leaves the lab.

**Status (2026-11-10):** Week 0, kickoff. The plan is a proposal until both of us agree to it.

## Who does what

| | Oscar | Emmanuel |
|---|---|---|
| Background | IT systems administration: networks, firewalls, Active Directory, Microsoft 365/Entra, healthcare compliance | Full-stack software engineering, now in Python and Django |
| In the lab | Proxmox host, networks, firewall, Active Directory, Entra ID, Windows clients, GPU for the model server | Django patient portal, OWASP Juice Shop, infrastructure as code, model server and its login proxy |
| Together | Wazuh (logging and detection), Nessus (scanning), weekly build session | |

## Projects

1. Vulnerability management
2. Logging and detection
3. Purple-team exercises
4. Identity and access
5. Securing an AI helpdesk agent
6. HIPAA risk assessment and ransomware tabletop

The week-by-week schedule, checkpoints, and local-model plan are in [docs/plan.md](docs/plan.md).

## Repository layout

| Path | Contents |
|---|---|
| [AGENTS.md](AGENTS.md) | Rules for AI agents, including the lab safety rules |
| [docs/plan.md](docs/plan.md) | Plan, owners, schedule, checkpoints |
| [docs/adr/](docs/adr/README.md) | Decision records |

Lab code, detection rules, the portal, and write-ups will be added as the projects start.

## Ground rules

Lab only, synthetic data only, no secrets in Git, and the model server is never exposed. Details are in [AGENTS.md](AGENTS.md#safety-rules-never-break-these).
