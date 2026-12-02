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

# The portal's database for tests, by digest. Major version 18 matches what the
# lab VM's Ubuntu packages, so tests run against what the lab runs.
postgres_image=postgres:18.7-trixie@sha256:64c8b0d31e4ab6ea665e8426ea406a94bf52de3c05b3a4a8bf713704eefa9328

backend_dir="$repo_root/portal/backend"

gitleaks_bin="$tools_dir/gitleaks-$gitleaks_version/gitleaks"
semgrep_rules_dir="$tools_dir/semgrep-rules-$semgrep_rules_commit"
# Installed from scripts/semgrep-requirements.txt, where every package is pinned by hash.
semgrep_venv="$tools_dir/semgrep-$semgrep_version"

# Runs a command in the portal backend's environment, offline. --locked refuses a
# lockfile that no longer matches pyproject.toml, so a version bumped without
# relocking can't pass on the old version.
backend() {
  (cd "$backend_dir" && uv run --locked --offline --quiet "$@")
}

semgrep() {
  SEMGREP_SEND_METRICS=off "$semgrep_venv/bin/semgrep" "$@"
}

# Copies the files Git would commit (tracked, plus new files it doesn't ignore)
# into <dest>, keeping symlinks as links, as Git stores them. Fails if any copy fails,
# so a file is never silently left out of a scan.
copy_commit_files() {
  local dest=$1 file status=0
  while IFS= read -r -d '' file; do
    [ -e "$file" ] || [ -L "$file" ] || continue  # deleted from the working tree
    mkdir -p -- "$dest/$(dirname -- "$file")" &&
      cp -P -p -- "$file" "$dest/$file" || status=1
  done < <(git ls-files -z --cached --others --exclude-standard)
  return "$status"
}

# Fails with the next step when setup hasn't run, so a missing tool never looks like a pass.
# The pre-push hook needs only gitleaks: require_tools secrets.
require_tools() {
  local missing=()
  [ -x "$gitleaks_bin" ] || missing+=("gitleaks $gitleaks_version")
  if [ "${1:-}" = secrets ]; then
    report_missing "${missing[@]}"
    return
  fi
  [ -f "$semgrep_rules_dir/.complete" ] || missing+=("Semgrep rules")
  [ -f "$semgrep_venv/.complete" ] || missing+=("Semgrep $semgrep_version")
  command -v uv >/dev/null 2>&1 || missing+=("uv")
  if ! docker info >/dev/null 2>&1; then
    echo "Docker isn't running, or this user can't reach it; the tests need it for their database." >&2
    return 1
  fi
  docker image inspect "$postgres_image" >/dev/null 2>&1 || missing+=("the Postgres test image")
  report_missing "${missing[@]}"
}

report_missing() {
  [ "$#" -eq 0 ] && return 0
  local list
  list=$(printf '%s, ' "$@")
  printf 'Missing: %s. Run scripts/setup.sh first.\n' "${list%, }" >&2
  return 1
}
