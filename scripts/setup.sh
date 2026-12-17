#!/usr/bin/env bash
# One-time setup for a clone: turns on the tracked Git hooks and downloads the
# pinned check tools into .tools/ (ignored). Safe to run again. Ubuntu only (ADR 0004).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source scripts/lib.sh

if [ "$(uname -s)" != Linux ] || ! grep -qiE '^(ID=ubuntu|ID_LIKE=.*ubuntu)' /etc/os-release 2>/dev/null; then
  echo "setup: this project develops on Ubuntu (or Ubuntu-based distros) only." >&2
  exit 1
fi

missing=()
for tool in git curl tar sha256sum uv docker; do
  command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "setup: install these first: ${missing[*]}" >&2
  exit 1
fi

case "$(uname -m)" in
  x86_64) arch=x64 gitleaks_sha256=$gitleaks_sha256_x64 ;;
  aarch64) arch=arm64 gitleaks_sha256=$gitleaks_sha256_arm64 ;;
  *) echo "setup: unsupported processor $(uname -m)." >&2; exit 1 ;;
esac

mkdir -p "$tools_dir"
# Inside .tools/, so finished folders move into place in one step on the same disk.
download_dir=$(mktemp -d "$tools_dir/.download.XXXXXX")
trap 'rm -rf "$download_dir"' EXIT

# Downloads a file and refuses it unless its SHA-256 matches the pinned value.
fetch() {
  local url=$1 sha=$2 out=$3
  curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 -o "$out" "$url"
  if ! printf '%s  %s\n' "$sha" "$out" | sha256sum --check --status; then
    echo "setup: checksum mismatch for $url; refusing it." >&2
    exit 1
  fi
}

if [ ! -x "$gitleaks_bin" ]; then
  archive="$download_dir/gitleaks.tar.gz"
  fetch "https://github.com/gitleaks/gitleaks/releases/download/v$gitleaks_version/gitleaks_${gitleaks_version}_linux_$arch.tar.gz" \
    "$gitleaks_sha256" "$archive"
  tar -xzf "$archive" -C "$download_dir" --no-same-owner gitleaks
  mkdir -p "$(dirname "$gitleaks_bin")"
  mv "$download_dir/gitleaks" "$gitleaks_bin"
fi

if [ ! -f "$semgrep_rules_dir/.complete" ]; then
  archive="$download_dir/semgrep-rules.tar.gz"
  fetch "https://codeload.github.com/semgrep/semgrep-rules/tar.gz/$semgrep_rules_commit" \
    "$semgrep_rules_sha256" "$archive"
  mkdir -p "$download_dir/rules"
  tar -xzf "$archive" -C "$download_dir/rules" --strip-components=1 --no-same-owner
  touch "$download_dir/rules/.complete"
  rm -rf "$semgrep_rules_dir"
  mv "$download_dir/rules" "$semgrep_rules_dir"
fi

# Semgrep and every dependency come from the hash-pinned list, so each clone gets
# the same verified packages. uv downloads Python 3.14 if it is missing.
# Built in place, because a virtual environment can't be moved; the marker file
# shows it finished.
if [ ! -f "$semgrep_venv/.complete" ]; then
  rm -rf "$semgrep_venv"
  uv venv --quiet --python "$semgrep_python" "$semgrep_venv"
  uv pip install --quiet --require-hashes --python "$semgrep_venv/bin/python" \
    -r scripts/semgrep-requirements.txt
  touch "$semgrep_venv/.complete"
fi

# The backend's Python and packages, exactly as locked. uv downloads Python if needed.
(cd "$backend_dir" && uv sync --quiet --locked)

if ! docker image inspect "$postgres_image" >/dev/null 2>&1; then
  docker pull --quiet "$postgres_image" >/dev/null
fi

# A relative path, so each worktree runs its own branch's hooks.
git config core.hooksPath .githooks

echo "setup: hooks on; gitleaks $gitleaks_version, Semgrep $semgrep_version and its rules, the backend environment, and Postgres for tests ready."
