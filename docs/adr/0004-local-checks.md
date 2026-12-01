# 0004. Local checks and a deploy recheck instead of hosted CI

- Status: Accepted 2026-12-01 by Emmanuel. Oscar to confirm, because it changes Checkpoint 1 and needs the hooks on both machines
- Date: 2026-12-01

## Context

The plan called for CI with secret and code scanning before any portal code. The repository is private on a GitHub plan without rulesets, so GitHub can't make a failing check block a merge or stop a push to `main`. People and agents build and review on their own machines.

## Options considered

- **Local checks in Git hooks, rechecked at deploy.** Chosen. One command runs everywhere, results come before a commit exists, and nothing reaches the lab without a clean recheck.
- **GitHub Actions.** It would mostly repeat the hooks, and a red check could not block a merge here. It does run on a machine neither person controls and doesn't depend on each clone's setup, though a commit message can skip it too; we give that up.
- **A CI server in the lab.** Another service to run, patch, and secure on a host that is already short of memory.
- **A hook framework (pre-commit, Husky, or lefthook).** A dependency to run two short scripts that Git can run directly.
- **Agent stop hooks.** They need a setup for each agent, run on every turn, and don't cover people's own commits.

## Decision

- **One check:** `scripts/check.sh` is what "the checks pass" means. It needs no secrets or special privileges, checks every tracked file and every new file Git doesn't ignore, stays quiet on success, and never fixes files. It runs gitleaks and Semgrep from the start, with Semgrep's rules fetched at setup from a pinned commit into an ignored folder so the check works offline. They are never committed, because their license doesn't allow distributing them and the repository may become public. Bandit, mypy, tests, svelte-check, ESLint, Prettier, and the generated-client check join as their code arrives. It takes the machine's `suite-slot` where that is installed and runs directly where it isn't.
- **Before a commit:** a tracked hook scans staged changes for secrets, then runs the check.
- **Before a push:** a tracked hook scans the full Git history for secrets, then builds and smoke-tests the app once there is one.
- **Setup:** one script turns the hooks on in a clone and reports missing tools. Tool versions are pinned, and downloaded tools are verified by checksum.
- **Deploy recheck:** a person runs `scripts/deploy.sh`; agents never do. It takes a clean copy of `main`, refuses anything else, and runs the checks, dependency audits, build, and smoke test. Database migration comes last. The checks get a short list of named variables and no secrets.
- **Audits:** pip-audit, `pnpm audit`, and Trivy run at deploy and weekly at the Tuesday session, so a new advisory or an outage doesn't block unrelated work.
- **Evidence:** each pull request records the check result for its exact commit.
- **Guards are proven:** a check counts only once it is shown failing on the mistake it exists for, starting with a planted fake secret. Guards aim at honest mistakes, not at someone trying to get past them.

## Trade-offs

- Anyone can skip a hook with `--no-verify`, and a clone without setup runs none. The deploy recheck is the backstop for what reaches the lab, but a leaked secret would already be in the pushed history.
- Hooks check the working tree, so unstaged changes can hide a broken commit. The deploy recheck covers the real commit.
- No check runs on a merge. A bad merge can sit on `main` until the next deploy.
- A new advisory can go unnoticed for a week, or three weeks over the holiday break, when there are no sessions.
- Project 1 imports local scan reports, so its write-up describes local gates rather than a CI pipeline.

## Revisit when

The repository becomes public or its plan gains rulesets, the check takes more than about 30 seconds, a hook is skipped or missing where commits are made, or a secret or broken merge reaches `main`.

## Sources

- GitHub: [about rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets)
- Semgrep: [rules license](https://semgrep.dev/legal/rules-license)
- Git: [hooks](https://git-scm.com/docs/githooks)
