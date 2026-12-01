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
  local file
  while IFS= read -r -d '' file; do
    [ -f "$file" ] || continue
    mkdir -p "$scan_dir/$(dirname "$file")"
    cp -p "$file" "$scan_dir/$file"
  done < <(git ls-files -z --cached --others --exclude-standard)
  (cd "$scan_dir" && "$gitleaks_bin" dir --no-banner --redact --log-level warn .)
}

code_scan() {
  local configs=() pack
  for pack in "${semgrep_rule_packs[@]}"; do
    configs+=(--config "$semgrep_rules_dir/$pack")
  done
  semgrep scan --metrics=off --disable-version-check --error --quiet "${configs[@]}" .
}

step "shell syntax" shell_syntax
step "secret scan (gitleaks)" secrets
step "code scan (Semgrep)" code_scan

if [ "${#failed[@]}" -gt 0 ]; then
  summary=$(printf '%s, ' "${failed[@]}")
  printf '\ncheck failed: %s\n' "${summary%, }"
  exit 1
fi
