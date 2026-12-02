# AGENTS.md

Honeypot Cheerios is a shared cybersecurity lab project between Emmanuel Jerez and Oscar Calderon. They build a small mock clinic in a home lab, then defend it, attack it, and write up what they learn, in six projects over twelve weeks. Every AI feature runs on a local model. The plan, owners, and schedule are in [docs/plan.md](docs/plan.md). Decisions are in [docs/adr/](docs/adr/README.md).

These rules apply to every AI agent working here. Each one states its reason.

## Safety rules (never break these)

- **Work only inside the lab.** Never scan, probe, attack, or copy configuration from any system outside the lab, including either person's employer or any cloud or internet host. Testing systems you don't own is illegal and could cost either person their job.
- **Synthetic data only.** Use generated records such as Synthea patients. Never real patient data, real credentials, or real company data. The lab imitates a clinic, so real PHI here would be a HIPAA problem.
- **No secrets in Git.** Keep credentials in `.env` files (ignored) or a secrets manager. Commit only `.env.example` with placeholder values. `scripts/check.sh` and the Git hooks scan for secrets with gitleaks ([ADR 0004](docs/adr/0004-local-checks.md)). A leaked credential in history is hard to remove and easy to find.
- **No raw system dumps in Git.** Before committing output from tools like `lshw`, `ip`, or a system report, keep only the facts the project needs. Remove serial numbers, MAC and IP addresses, disk UUIDs, and people's names, including in filenames. They identify real hardware and people, and the repo may become public; gitleaks looks for credentials, so don't expect it to catch them.
- **The model server is never open.** It listens only on the lab's AI network, behind an authenticating proxy, from the first day. Do not bind it to all interfaces or forward its port. Ollama has no login by default, and exposed model servers were widely scanned and exploited in 2026 (CVE-2026-7482).
- **Approved model files only.** Download weights only from known publishers, record each file's SHA-256 in the approved-model list, and avoid pickle-format weights. Model files can carry code, so they are part of the supply chain.
- **Attack tools point at lab targets only.** Burp, ZAP, BloodHound, password spraying, and prompt-injection tests run against lab addresses. Put the target range in each script or config so a typo can't reach anything else.

## Working with Emmanuel and Oscar

- **They own design decisions.** Present options with trade-offs and a recommendation, then wait. Both need to explain and defend this work in interviews.
- **Say who built what.** Commits, pull requests, and write-ups name the person responsible. Never credit one person with the other's work. Interviewers will ask.
- **Hand-written work stays hand-written.** When either person says they are writing something themselves for practice, review it or answer questions, but do not write it for them.
- **Teach while building.** Oscar comes from IT infrastructure and Emmanuel from software. Explain the why behind security and code choices in plain language, so each can learn the other's side.
- **Keep careers out of this repo.** No job searches, employer details, salaries, or resume material. The repo may become public, and those belong in each person's own records.

## Engineering

- **Plan before code.** Keep diffs small, one concern each. Small changes are easier to review and to explain later.
- **Never claim it works without running it.** Report failures verbatim. Security work is only as good as its evidence.
- **Stack (proposed, see [docs/plan.md](docs/plan.md)):** Proxmox VE for the lab ([ADR 0001](docs/adr/0001-proxmox-ve-hypervisor.md)). Latest stable Python, Svelte, and SvelteKit. Django 6.1, Django Ninja with Pydantic, and Postgres for the mock patient portal, with a static SvelteKit front end ([ADR 0003](docs/adr/0003-portal-architecture.md)). uv for Python packages and pnpm for JavaScript. Wazuh for logging and detection, Nessus Essentials for scanning, Terraform and Ansible for infrastructure. A local model server, with the model chosen in Week 2 ([ADR 0002](docs/adr/0002-local-models-only.md)). Confirm current versions and security advisories before adding or upgrading anything.
- **Local checks, no hosted CI.** Don't add GitHub Actions or another CI service ([ADR 0004](docs/adr/0004-local-checks.md)). GitHub can't block a merge on this plan, so the hooks and the deploy recheck are the only gates.
  - Run `scripts/setup.sh` once per clone and once in each new worktree. It turns on the hooks and downloads the pinned tools into `.tools/`, checking each download's SHA-256; Semgrep's packages come from the hash-pinned `scripts/semgrep-requirements.txt`. Development is on Ubuntu only.
  - `scripts/check.sh` is what "the checks pass" means. Run it before saying a change is done, and record its result for the exact commit in the pull request. Never skip a hook with `--no-verify`.
  - When you change `scripts/`, `.githooks/`, or any `.gitignore`, `.semgrepignore`, `.gitleaks.toml`, `.gitleaksignore`, or `pyproject.toml`, `scripts/test-checks.sh` must still pass; the pre-commit hook runs it. It plants a fake secret and unsafe code in a throwaway copy. A new check gets a case there that fails without it.
  - The portal backend lives in `portal/backend`; run its commands there with `uv run`. Its tests need Docker, because `scripts/with-test-db.sh` gives each run its own throwaway Postgres.
  - Leave deploying to a person.
- **Record decisions.** Add a dated record to `docs/adr/NNNN-title.md` with context, options and why each lost, the decision, and when to revisit. Never rewrite a past record; supersede it with a new one that links back. This keeps the reasoning that interviewers ask about.
- **Keep status in step.** When a status, date, or open question changes, update every place that states it in the same change: `README.md`, `docs/plan.md`, `docs/schedule.html`, and any runbook. Copies that disagree leave readers unsure which to trust.
- **Prove isolation over IPv4 and IPv6.** When you write or test network separation, close and test both, including IPv6 link-local addresses and the hypervisor host itself. Leaving an address empty doesn't turn IPv6 off, and an IPv4-only test would pass anyway.
- **Write-ups** go in `docs/writeups/NN-project-name.md`: the problem, the attack or risk, detection, the fix, who did what, and what was learned.

## GitHub

- `gh` isn't installed. Use `gh-agent` for GitHub API work (pull requests) and plain `git` for clone, fetch, and push.
- GitHub doesn't protect the default branch on this plan, so nothing would stop a push to it. Never push to it. Work on a branch and open a pull request. Push or open pull requests only when asked.
- Never commit `.claude/settings.local.json`, `.env`, Terraform state, VM images, packet captures, or model weights. `.gitignore` covers these; check `git status` before committing anyway.
