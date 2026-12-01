#!/usr/bin/env bash
# Shows that the checks catch what they exist for (ADR 0004: guards are proven).
# Runs the real hooks and check.sh against planted problems in a throwaway copy
# of the working tree. The pre-commit hook runs this when scripts/ or .githooks/
# change. Prints nothing when every case behaves; exits 1 and explains otherwise.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
source scripts/lib.sh
require_tools || exit 1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
repo="$work/repo"
failures=0

# The throwaway repository ignores the user's Git config, so its commits run no
# hooks of their own and need no signing.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

mkdir -p "$repo"
while IFS= read -r -d '' file; do
  [ -f "$file" ] || continue
  mkdir -p "$repo/$(dirname "$file")"
  cp -p "$file" "$repo/$file"
done < <(git ls-files -z --cached --others --exclude-standard)
ln -s "$tools_dir" "$repo/.tools"
git -C "$repo" init --quiet -b main
git -C "$repo" add -A
git -C "$repo" commit --quiet -m baseline

# A random token in GitHub's format, made at run time so no file here holds one.
fake_token() {
  printf 'ghp_%s' "$(LC_ALL=C tr -dc 'A-Za-z0-9' < <(head -c 600 /dev/urandom) | head -c 36)"
}

# expect <name> <exit status> <text the output must contain, or ""> <command...>
expect() {
  local name=$1 want_status=$2 want_text=$3 output status
  shift 3
  output=$(cd "$repo" && "$@" 2>&1)
  status=$?
  if [ "$status" -ne "$want_status" ] || { [ -n "$want_text" ] && ! grep -qF -- "$want_text" <<<"$output"; }; then
    failures=$((failures + 1))
    printf 'FAIL: %s (exit %s, wanted %s%s)\n%s\n\n' "$name" "$status" "$want_status" \
      "${want_text:+ and \"$want_text\"}" "$output"
  fi
}

zero=0000000000000000000000000000000000000000
push_line() { printf 'refs/heads/main %s refs/heads/main %s\n' "$1" "$zero"; }

# Clean tree: everything passes, and check.sh leaves ignored files such as .env alone.
printf 'GITHUB_TOKEN=%s\n' "$(fake_token)" >"$repo/.env"
printf 'clean\n' >"$repo/notes.txt"
git -C "$repo" add notes.txt
expect "pre-commit passes a clean change, with a secret only in .env" 0 "" .githooks/pre-commit
expect "pre-push passes on clean history" 0 "" bash -c "$(declare -f push_line); zero=$zero; push_line \$(git rev-parse HEAD) | .githooks/pre-push"
git -C "$repo" reset --quiet
rm "$repo/.env" "$repo/notes.txt"

# A staged secret is refused before any commit exists.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/config.py"
git -C "$repo" add config.py
expect "pre-commit refuses a staged secret" 1 "likely secret in the staged changes" .githooks/pre-commit
git -C "$repo" rm --quiet --cached config.py
rm "$repo/config.py"

# check.sh scans new files Git would commit, runs every step, and names each failure.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/leak.txt"
printf 'import subprocess\n\n\ndef run(cmd):\n    return subprocess.call(cmd, shell=True)\n' >"$repo/unsafe.py"
expect "check reports an untracked secret and unsafe code" 1 "check failed: secret scan (gitleaks), code scan (Semgrep)" scripts/check.sh
rm "$repo/leak.txt" "$repo/unsafe.py"

# A secret committed without the hook, then deleted, is still in the history being pushed.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/old.py"
git -C "$repo" add old.py
git -C "$repo" commit --quiet -m "add a secret"
git -C "$repo" rm --quiet old.py
git -C "$repo" commit --quiet -m "delete it again"
expect "pre-push refuses a secret in history" 1 "likely secret in the history being pushed" bash -c "$(declare -f push_line); zero=$zero; push_line \$(git rev-parse HEAD) | .githooks/pre-push"

if [ "$failures" -gt 0 ]; then
  echo "test-checks: $failures case(s) failed."
  exit 1
fi
