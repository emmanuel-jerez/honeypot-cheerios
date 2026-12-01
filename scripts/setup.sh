#!/usr/bin/env bash
# One-time setup for a clone: turns on the tracked Git hooks and downloads the
# pinned check tools into .tools/ (ignored). Safe to run again. Ubuntu only (ADR 0004).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source scripts/lib.sh

if [ "$(uname -s)" != Linux ] || ! grep -qi '^ID=ubuntu' /etc/os-release 2>/dev/null; then
  echo "setup: this project develops on Ubuntu only." >&2
  exit 1
fi

missing=()
for tool in git curl tar sha256sum uv; do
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

download_dir=$(mktemp -d)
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

mkdir -p "$tools_dir"

if [ ! -x "$gitleaks_bin" ]; then
  archive="$download_dir/gitleaks.tar.gz"
  fetch "https://github.com/gitleaks/gitleaks/releases/download/v$gitleaks_version/gitleaks_${gitleaks_version}_linux_$arch.tar.gz" \
    "$gitleaks_sha256" "$archive"
  mkdir -p "$(dirname "$gitleaks_bin")"
  tar -xzf "$archive" -C "$(dirname "$gitleaks_bin")" gitleaks
fi

if [ ! -d "$semgrep_rules_dir" ]; then
  archive="$download_dir/semgrep-rules.tar.gz"
  fetch "https://codeload.github.com/semgrep/semgrep-rules/tar.gz/$semgrep_rules_commit" \
    "$semgrep_rules_sha256" "$archive"
  mkdir -p "$download_dir/rules"
  tar -xzf "$archive" -C "$download_dir/rules" --strip-components=1
  mv "$download_dir/rules" "$semgrep_rules_dir"
fi

# Fills uv's cache, so check.sh can run Semgrep offline.
SEMGREP_SEND_METRICS=off uv tool run --quiet --python "$semgrep_python" \
  --from "semgrep==$semgrep_version" semgrep --version >/dev/null

# A relative path, so each worktree runs its own branch's hooks.
git config core.hooksPath .githooks

echo "setup: hooks on; gitleaks $gitleaks_version, Semgrep $semgrep_version, and its rules ready."
