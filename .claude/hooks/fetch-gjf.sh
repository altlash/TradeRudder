#!/usr/bin/env bash
# .claude/hooks/fetch-gjf.sh — one-time setup: download google-java-format for format-on-edit.sh.
# Project-specific (not from the component notes). The jar is git-ignored (.claude/hooks/lib/*.jar).
# Version matches the Spotless config in backend/buildSrc, so the hook and `spotlessCheck` agree.
set -euo pipefail
version="2.0.0"
sha256="c78feb48c549fa7114b7ea11db3b456808f7b371ffe84e6643a44dd2f9588639"
url="https://repo1.maven.org/maven2/com/google/googlejavaformat/google-java-format/$version/google-java-format-$version-all-deps.jar"
dest="$(cd "$(dirname "$0")" && pwd)/lib/google-java-format-all-deps.jar"
if [[ -f "$dest" ]] && [[ "$(shasum -a 256 "$dest" | cut -d' ' -f1)" == "$sha256" ]]; then
  echo "google-java-format $version already installed."; exit 0
fi
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
curl -sSfL -o "$tmp" "$url"
[[ "$(shasum -a 256 "$tmp" | cut -d' ' -f1)" == "$sha256" ]] || { echo "Checksum mismatch; not installing." >&2; exit 1; }
mv "$tmp" "$dest"; trap - EXIT
echo "Installed google-java-format $version (needs Java 21 or newer)."
