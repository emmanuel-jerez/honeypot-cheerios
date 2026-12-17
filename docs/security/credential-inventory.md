# Credential and secret inventory

As of 2026-12-16. Tracks **what** credentials and sensitive artifacts exist, **who** owns them, **MFA status**, and **where** they are stored.

> **Never put actual passwords, passphrases, API keys, tokens, recovery codes, or personal emails in this file or anywhere in Git.** Shared secrets live in the KeePassXC vault ([ADR 0007](../adr/0007-secrets-sharing.md)), protected by a master passphrase plus a `.keyx` key file stored only on Emmanuel's and Oscar's laptops.

## Shared vault

- **Tool:** KeePassXC (`.kdbx` + separate `.keyx` key file)
- **Lead:** Oscar (setup, server storage, and offsite replication)
- **Canonical `.kdbx` location:** Lab server (replicated offsite and to both laptops so recovery works even if the server is down)
- **`.keyx` key file location:** Emmanuel's and Oscar's laptops only — never on the server, never in the offsite backup, never in Git

## Current credentials

| System | Account / secret | Owner | Shared? | MFA | Where it is stored | Status |
|---|---|---|---|---|---|---|
| Proxmox VE (`10.10.1.2`) | `root` password | Oscar | Yes | No (behind Tailscale + MFA) | Shared KeePassXC vault | Active (move to vault once set up) |
| Proxmox VE (`10.10.1.2`) | `emmanuel` Linux / `sudo` account + SSH key | Emmanuel | No | SSH key + Tailscale MFA | Emmanuel's laptop (SSH key) / personal password store | Active |
| OPNsense (`10.10.1.1`) | `root` web UI & console password | Oscar | Yes | No (behind Tailscale + MFA) | Shared KeePassXC vault | Active (move to vault once set up) |
| OPNsense (`10.10.1.1`) | Encrypted config backup file + passphrase | Oscar | Yes | N/A | Backup file stored outside Git; passphrase in shared KeePassXC vault | Active |
| Tailscale | Oscar's sign-in account (Admin) | Oscar | No | Yes (confirmed 2026-12-10) | Oscar's personal password manager | Active |
| Tailscale | Emmanuel's sign-in account | Emmanuel | No | Yes (confirmed 2026-12-15) | Emmanuel's personal password manager | Active |
| Sensitive infrastructure notes | Site 1 router IP, tailnet name, recovery codes | Together | Yes | N/A | Shared KeePassXC vault (Secure Notes) | Active (move to vault once set up) |

## Planned credentials (Week 2+)

| System | Account / secret | Owner | Shared? | Where it will be stored |
|---|---|---|---|---|
| Active Directory | Domain Admin & DSRM passwords | Oscar | Yes | Shared KeePassXC vault |
| Entra ID tenant | Break-glass admin & lab admin accounts | Oscar | Yes | Shared KeePassXC vault (with MFA) |
| Patient portal & Postgres | Django `SECRET_KEY`, DB credentials | Emmanuel | Yes | Local `.env` (gitignored) + shared KeePassXC vault |
| Local model proxy | Proxy auth tokens / API keys | Emmanuel | Yes | Local `.env` (gitignored) + shared KeePassXC vault |
| Wazuh & Nessus | Admin UI passwords & agent keys | Together | Yes | Shared KeePassXC vault |
