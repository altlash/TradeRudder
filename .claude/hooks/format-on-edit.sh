#!/usr/bin/env bash
# .claude/hooks/format-on-edit.sh
set -uo pipefail

proj_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
jar="$proj_dir/.claude/hooks/lib/google-java-format-all-deps.jar"

input="$(cat)"
file_path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
[[ "$file_path" == *.java ]] || exit 0
if [[ "$file_path" != /* ]]; then   # relative path: resolve against the session's cwd
  cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
  file_path="${cwd:-$proj_dir}/$file_path"
fi
[[ -f "$file_path" ]] || exit 0

# A missing jar/JVM is a setup problem for the maintainer, not something Claude should "fix":
# non-blocking error (exit 1), shown to the user, edit stands unformatted.
if ! command -v java >/dev/null 2>&1 || [[ ! -f "$jar" ]]; then
  echo "format-on-edit: java or $jar not found — skipping formatting." >&2
  exit 1
fi

# google-java-format exits non-zero when it can't parse the file (and leaves it untouched).
# That's worth telling Claude: PostToolUse exit 2 feeds stderr back to it.
if ! err=$(java -jar "$jar" --replace "$file_path" 2>&1); then
  {
    echo "google-java-format could not format $file_path (file left as written) — it usually means the file doesn't parse:"
    echo "$err" | tail -n 20
  } >&2
  exit 2
fi
exit 0
