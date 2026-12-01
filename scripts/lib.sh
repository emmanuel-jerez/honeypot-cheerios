# Shared settings for setup.sh, check.sh, and the Git hooks (ADR 0004).
# Sourced, not run. Ubuntu only: the project develops on Ubuntu, on x86-64 or ARM.

repo_root=$(git rev-parse --show-toplevel)
tools_dir="$repo_root/.tools"

# Pinned tools. Change a version and its checksums together, after checking the
# release's advisories (AGENTS.md, "Stack").
gitleaks_version=8.30.1
# From gitleaks_8.30.1_checksums.txt on the GitHub release.
gitleaks_sha256_x64=551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb
gitleaks_sha256_arm64=e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080
semgrep_version=1.187.0
# Semgrep doesn't list Python 3.15 yet, so it runs in its own Python 3.14 environment.
semgrep_python=3.14
# Semgrep's community rules, fetched at setup from a pinned commit and never
# committed: their license doesn't allow distributing them.
semgrep_rules_commit=a5ad1714f00c9f7fde980cab0ea1d6dc6d414fd2
semgrep_rules_sha256=e5a7ec33035fc7707b87385cb99e1228c76b1604efe5439e92891f3005714cc3
semgrep_rule_packs=(python javascript typescript bash yaml dockerfile)

gitleaks_bin="$tools_dir/gitleaks-$gitleaks_version/gitleaks"
semgrep_rules_dir="$tools_dir/semgrep-rules-$semgrep_rules_commit"

semgrep() {
  SEMGREP_SEND_METRICS=off uv tool run --offline --quiet --python "$semgrep_python" \
    --from "semgrep==$semgrep_version" semgrep "$@"
}

# Fails with the next step when setup hasn't run, so a missing tool never looks like a pass.
require_tools() {
  local missing=()
  [ -x "$gitleaks_bin" ] || missing+=("gitleaks $gitleaks_version")
  [ -d "$semgrep_rules_dir" ] || missing+=("Semgrep rules")
  command -v uv >/dev/null 2>&1 || missing+=("uv")
  if [ "${#missing[@]}" -gt 0 ]; then
    local list
    list=$(printf '%s, ' "${missing[@]}")
    printf 'Missing: %s. Run scripts/setup.sh first.\n' "${list%, }" >&2
    return 1
  fi
}
