#!/usr/bin/env bash
# Shows that the checks catch what they exist for (ADR 0004: guards are proven).
# Runs the real hooks and check.sh against planted problems in a throwaway copy
# of the working tree. The pre-commit hook runs this when the checks, or a file
# that changes what they scan, change; the hook lists which. Prints nothing when
# every case behaves; exits 1 and explains otherwise.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
source scripts/lib.sh
require_tools || exit 1

# A hook exports variables such as GIT_DIR and GIT_INDEX_FILE that point at the
# real repository. Clear them, or the throwaway commits below would land there.
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)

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
copy_commit_files "$repo" || { echo "test-checks: could not copy the working tree"; exit 1; }
ln -s "$tools_dir" "$repo/.tools"
git -C "$repo" init --quiet -b main
git -C "$repo" add -A
git -C "$repo" commit --quiet -m baseline
baseline=$(git -C "$repo" rev-parse HEAD)
# Used by the decoy case below: stop once the throwaway repository exists.
[ "${1:-}" = --baseline-only ] && exit 0

# A random token in GitHub's format, made at run time so no file here holds one.
fake_token() {
  printf 'ghp_%s' "$(LC_ALL=C tr -dc 'A-Za-z0-9' < <(head -c 600 /dev/urandom) | head -c 36)"
}

# expect <name> <exit status> <texts the output must all contain, joined by "|", or ""> <command...>
expect() {
  local name=$1 want_status=$2 want_text=$3 output status text missing=0
  shift 3
  output=$(cd "$repo" && "$@" 2>&1)
  status=$?
  if [ -n "$want_text" ]; then
    while IFS= read -r -d '|' text; do
      grep -qF -- "$text" <<<"$output" || missing=1
    done <<<"$want_text|"
  fi
  if [ "$status" -ne "$want_status" ] || [ "$missing" -ne 0 ]; then
    failures=$((failures + 1))
    printf 'FAIL: %s (exit %s, wanted %s%s)\n%s\n\n' "$name" "$status" "$want_status" \
      "${want_text:+ and \"$want_text\"}" "$output"
  fi
}

zero=0000000000000000000000000000000000000000
push_line() { printf 'refs/heads/main %s refs/heads/main %s\n' "$1" "$zero"; }

# Clean tree: everything passes, and check.sh leaves ignored files such as .env alone.
printf 'GITHUB_TOKEN=%s\n' "$(fake_token)" >"$repo/.env"
mkdir -p "$repo/.venv"
printf 'import subprocess\n\n\ndef run(cmd):\n    return subprocess.call(cmd, shell=True)\n' >"$repo/.venv/unsafe.py"
printf 'clean\n' >"$repo/notes.txt"
git -C "$repo" add notes.txt
expect "pre-commit passes a clean change, with problems only in ignored files" 0 "" .githooks/pre-commit
expect "pre-push passes on clean history" 0 "" bash -c "$(declare -f push_line); zero=$zero; push_line \$(git rev-parse HEAD) | .githooks/pre-push"
git -C "$repo" reset --quiet
rm -r "$repo/.env" "$repo/.venv" "$repo/notes.txt"

# A staged secret is refused before any commit exists.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/config.py"
git -C "$repo" add config.py
expect "pre-commit refuses a staged secret" 1 "likely secret in the staged changes" .githooks/pre-commit
git -C "$repo" rm --quiet --cached config.py
rm "$repo/config.py"

# check.sh scans new files Git would commit, runs every step, and names each failure.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/leak.txt"
printf 'import subprocess\n\n\ndef run(cmd):\n    return subprocess.call(cmd, shell=True)\n' >"$repo/unsafe.py"
printf 'if then\n' >"$repo/scripts/broken.sh"
# A Django warning alone (admin.W411: the admin needs the request context
# processor) fails the check; makemigrations would only print it.
cp "$repo/portal/backend/config/settings.py" "$work/settings.py.orig"
sed -i '/"django.template.context_processors.request",/d' "$repo/portal/backend/config/settings.py"
expect "check reports broken shell, an untracked secret, unsafe code, and a Django warning" 1 "check failed: shell syntax, secret scan (gitleaks), code scan (Semgrep), Django checks" scripts/check.sh
rm "$repo/leak.txt" "$repo/unsafe.py" "$repo/scripts/broken.sh"
cp "$work/settings.py.orig" "$repo/portal/backend/config/settings.py"

# Odd names and folders other tools skip by default are still checked: a file
# named like an option, and code under tests/, which Semgrep would skip on its own.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/-leak.txt"
mkdir -p "$repo/tests"
printf 'import subprocess\n\n\ndef run(cmd):\n    return subprocess.call(cmd, shell=True)\n' >"$repo/tests/unsafe.py"
# A file the scan can't read fails the check instead of being skipped.
printf 'clean\n' >"$repo/unreadable.txt"
chmod 000 "$repo/unreadable.txt"
expect "check finds a secret in a file named like an option, code under tests/, and an unreadable file" 1 \
  "check failed: secret scan (gitleaks), code scan (Semgrep)|leaks found|could not copy every file to scan" scripts/check.sh
rm -rf -- "$repo/-leak.txt" "$repo/tests" "$repo/unreadable.txt"

# A secret committed without the hook, then deleted, is still in the history being pushed.
printf 'token = "%s"\n' "$(fake_token)" >"$repo/old.py"
git -C "$repo" add old.py
git -C "$repo" commit --quiet -m "add a secret"
git -C "$repo" rm --quiet old.py
git -C "$repo" commit --quiet -m "delete it again"
secret_tip=$(git -C "$repo" rev-parse HEAD)
# Pushed by name from another branch, so the hook must scan what is pushed, not HEAD.
git -C "$repo" checkout --quiet -b clean "$baseline"
expect "pre-push refuses a secret in the pushed branch's history" 1 "likely secret in the history being pushed" bash -c "$(declare -f push_line); zero=$zero; push_line $secret_tip | .githooks/pre-push"

# The backend's checks each catch their own kind of mistake: a type error, a
# weak hash, a model change without a migration, and a failing test.
backend="$repo/portal/backend"
cp "$backend/accounts/models.py" "$work/models.py.orig"
printf 'def broken() -> int:\n    return "not an int"\n' >"$backend/accounts/planted_types.py"
printf 'import hashlib\n\n\ndef digest(data: bytes) -> str:\n    return hashlib.md5(data).hexdigest()\n' >"$backend/accounts/planted_security.py"
printf '    nickname = models.CharField(max_length=10, default="")\n' >>"$backend/accounts/models.py"
printf 'def test_planted() -> None:\n    assert 1 == 2\n' >"$backend/tests/test_planted.py"
expect "check reports a type error, a weak hash, a missing migration, and a failing test" 1 \
  "Python types (mypy)|Python security (Bandit)|Django checks|Python tests (pytest)" scripts/check.sh
rm "$backend/accounts/planted_types.py" "$backend/accounts/planted_security.py" "$backend/tests/test_planted.py"
cp "$work/models.py.orig" "$backend/accounts/models.py"

# A version changed in pyproject.toml without relocking fails, rather than
# passing on the old locked version.
cp "$backend/pyproject.toml" "$work/pyproject.toml.orig"
sed -i 's/"django==6.1.3"/"django==6.1.2"/' "$backend/pyproject.toml"
expect "check refuses a lockfile that no longer matches pyproject.toml" 1 "Python lockfile (uv) failed" scripts/check.sh
cp "$work/pyproject.toml.orig" "$backend/pyproject.toml"

# Run from a hook, this script must leave the real repository alone. Point Git's
# variables at a decoy repository and check that it gets no commit and no staged file.
decoy="$work/decoy"
git init --quiet "$decoy"
expect "test-checks ignores the Git variables a hook exports" 0 "" \
  env GIT_DIR="$decoy/.git" GIT_INDEX_FILE="$decoy/.git/index" scripts/test-checks.sh --baseline-only
if git -C "$decoy" rev-parse --quiet --verify HEAD >/dev/null || [ -n "$(git -C "$decoy" ls-files)" ]; then
  failures=$((failures + 1))
  echo "FAIL: test-checks wrote to the repository its caller's Git variables point at"
fi

# The pre-commit hook reruns these tests when the checks change, including a file
# renamed out of them. A stand-in that always fails shows whether it ran.
git -C "$repo" checkout --quiet main
printf '#!/usr/bin/env bash\necho "guard tests ran"\nexit 1\n' >"$repo/scripts/test-checks.sh"
git -C "$repo" add scripts/test-checks.sh
expect "pre-commit reruns the guard tests when scripts/ changes" 1 "guard tests ran" .githooks/pre-commit
git -C "$repo" reset --quiet
git -C "$repo" mv .githooks/pre-push moved-pre-push
expect "pre-commit reruns the guard tests when a file moves out of .githooks/" 1 "guard tests ran" .githooks/pre-commit
git -C "$repo" reset --quiet
for path in "scripts/café.sh" ".gitleaks.toml" ".gitleaksignore" "app/.semgrepignore" "app/.gitignore" "portal/backend/pyproject.toml"; do
  mkdir -p "$repo/$(dirname -- "$path")"
  printf '# test\n' >"$repo/$path"
  git -C "$repo" add -- "$path"
  expect "pre-commit reruns the guard tests when $path changes" 1 "guard tests ran" .githooks/pre-commit
  git -C "$repo" reset --quiet
done

if [ "$failures" -gt 0 ]; then
  echo "test-checks: $failures case(s) failed."
  exit 1
fi
