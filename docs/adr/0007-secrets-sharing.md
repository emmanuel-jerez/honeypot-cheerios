# 0007. Shared secrets storage: KeePassXC with server copy and offsite backup

- Status: Proposed 2026-12-16 (Oscar leads; awaiting Emmanuel's confirmation)
- Date: 2026-12-16

## Context

The lab now has Proxmox, OPNsense, Tailscale, and encrypted firewall backups, and Week 2 will add Active Directory, Windows clients, Postgres, the patient portal, Wazuh, and the local model proxy. Both Emmanuel and Oscar need a secure way to share lab passwords, recovery codes, backup passphrases, and sensitive infrastructure notes (such as site router addresses) without committing any secret to Git.

## Options considered

- **KeePassXC (`.kdbx` database) stored on the lab server with offsite replication.** Chosen. Fully local and open-format (AES-256 or ChaCha20 with Argon2id key derivation), no cloud vendor account required, and both laptops can keep a synced/replicated copy so credentials remain reachable even when Proxmox or OPNsense is down. Requires a disciplined sync/merge workflow and out-of-band handling of the master passphrase and key file.
- **Bitwarden (Free 2-user Organization).** Zero-knowledge cloud vault with real-time sync across laptops and no merge conflicts. Not chosen because we prefer to keep lab secrets self-managed in an open local format rather than depending on a third-party cloud service.
- **1Password (Families / Teams).** Strong UX and CLI integration, but carries a recurring monthly cost.
- **Self-hosted Vaultwarden inside the lab.** Avoids third-party cloud hosting, but creates a bootstrap (chicken-and-egg) problem: if Proxmox or OPNsense goes down, the vault holding the recovery credentials is unreachable.
- **Encrypted messaging (Signal) as a store.** Good for one-time handoffs, but poor as a long-term secret store—hard to organize, easy to lose in chat history, and no structured inventory or rotation tracking.

## Decision

- Use **KeePassXC** as the shared secret store for lab credentials, backup passphrases, recovery codes, and sensitive notes (Oscar leads setup and replication).
- Store the canonical `.kdbx` database on the lab server and replicate a backup copy offsite (and/or to both laptops) so lab recovery never depends on the server being up.
- Protect the `.kdbx` database with **both** a strong master passphrase **and** a KeePassXC key file (`.keyx`). Keep the `.keyx` file **only** on Emmanuel's and Oscar's laptops—never on the lab server, never in the offsite backup, and never in Git.
- Never commit `.kdbx` or `.keyx` files to Git (`.gitignore` excludes both).
- If both people edit the database before syncing, reconcile using KeePassXC's built-in **Database → Merge from Database…** rather than overwriting.
- Track *what* credentials exist and *where* they are stored in [docs/security/credential-inventory.md](../security/credential-inventory.md), with zero secret values in the repo.

## Trade-offs

- **Sync discipline:** Unlike a cloud password manager, KeePassXC operates on a local file, so concurrent edits require merging.
- **Key file hygiene:** Losing the `.keyx` file (or forgetting the master passphrase) locks out the database, so both Emmanuel and Oscar must keep their local copy of the `.keyx` file backed up safely outside the server and offsite `.kdbx` backup.

## Revisit when

- Concurrent edits or secret rotation become frequent enough that merge conflicts slow work down.
- Automated secret injection for Terraform, Ansible, or the portal needs a CLI-first or API-backed secrets manager.
