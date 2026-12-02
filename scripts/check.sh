#!/usr/bin/env bash
# The project's one check (ADR 0004): what "the checks pass" means. Needs no
# secrets or network, checks every tracked file and every new file Git doesn't
# ignore, prints nothing when everything passes, and never changes files.
set -uo pipefail

# A full check takes its turn with the machine's other suites, where suite-slot exists.
if [ "${1:-}" != --in-slot ] && command -v suite-slot >/dev/null 2>&1; then
  exec suite-slot "$0" --in-slot
fi

cd "$(git rev-parse --show-toplevel)" || exit 1
source scripts/lib.sh
require_tools || exit 1

failed=()
log=$(mktemp)
scan_dir=$(mktemp -d)
trap 'rm -rf "$log" "$scan_dir"' EXIT

# Runs every step even after a failure, so one run reports every problem.
step() {
  local name=$1
  shift
  if ! "$@" >"$log" 2>&1; then
    failed+=("$name")
    printf '== %s failed\n' "$name"
    cat "$log"
  fi
}

shell_syntax() {
  local file status=0
  for file in scripts/*.sh .githooks/*; do
    bash -n "$file" || status=1
  done
  return "$status"
}

# gitleaks scans a copy of exactly the files Git would commit, so ignored files
# such as .env, which hold real credentials by design, stay out of it.
secrets() {
  local status=0
  copy_commit_files "$scan_dir" || { echo "could not copy every file to scan"; status=1; }
  (cd "$scan_dir" && "$gitleaks_bin" dir --no-banner --redact --log-level warn .) || status=1
  return "$status"
}

code_scan() {
  local configs=() pack
  for pack in "${semgrep_rule_packs[@]}"; do
    configs+=(--config "$semgrep_rules_dir/$pack")
  done
  semgrep scan --metrics=off --disable-version-check --error --quiet "${configs[@]}" .
}

# The settings refuse to load without a secret key, so the checks get a throwaway one.
check_secret_key=$(LC_ALL=C tr -dc 'A-Za-z0-9' < <(head -c 300 /dev/urandom) | head -c 50)
export DJANGO_SECRET_KEY="$check_secret_key"

python_lockfile() { (cd "$backend_dir" && uv lock --check --offline --quiet); }
python_types() { backend mypy .; }
python_security() { backend bandit -c pyproject.toml -r . -q; }
# System checks, migrations that match the models, and the tests, against a throwaway Postgres.
django_checks() {
  scripts/with-test-db.sh bash -c 'source scripts/lib.sh &&
    backend python manage.py check --fail-level WARNING &&
    backend python manage.py makemigrations --check --dry-run'
}
python_tests() { scripts/with-test-db.sh bash -c 'source scripts/lib.sh && backend pytest -q -p no:cacheprovider'; }

step "shell syntax" shell_syntax
step "secret scan (gitleaks)" secrets
step "code scan (Semgrep)" code_scan
step "Python lockfile (uv)" python_lockfile
step "Python types (mypy)" python_types
step "Python security (Bandit)" python_security
step "Django checks" django_checks
step "Python tests (pytest)" python_tests

if [ "${#failed[@]}" -gt 0 ]; then
  summary=$(printf '%s, ' "${failed[@]}")
  printf '\ncheck failed: %s\n' "${summary%, }"
  exit 1
fi
