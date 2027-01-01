#!/usr/bin/env bash
# .claude/hooks/format-and-lint-biome.sh
# PostToolUse (Edit|MultiEdit|Write): Biome formats (and organizes imports), THEN lints,
# the one edited file. Lint findings are reported, never auto-fixed.
set -uo pipefail

source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/detect-package-manager.sh"

input="$(cat)"
file_path="$(echo "$input" | jq -r '.tool_input.file_path // empty')"
proj_dir="${CLAUDE_PROJECT_DIR:-.}"
export NO_COLOR=1

[[ -z "$file_path" || ! -f "$file_path" ]] && exit 0
[[ "$file_path" == */node_modules/* ]] && exit 0
in_project "$file_path" || exit 0   # never format files outside the project
proj_dir=$(project_root); file_path=$(abs_path "$file_path")
case "$file_path" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.mts|*.cts|*.json|*.jsonc|*.graphql|*.gql|*.css) ;;
  *) exit 0 ;;
esac

pkg_root=$(find_package_root "$file_path") || pkg_root="$proj_dir"
biome=$(find_bin "$pkg_root" biome) || exit 0   # Biome not installed here — nothing to do.
rel_file="${file_path#"$proj_dir"/}"

emit() { jq -n --arg m "$1" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $m}}'; }

# Biome finds biome.json by walking up from the working directory, so run it
# from the edited file's package: a nested config ("root": false) applies there,
# and the root config otherwise.

# --- Step 1: format + organize imports, lint rules disabled for this pass ---
fmt_note=""
if ! fmt_out=$(cd "$pkg_root" && "$biome" check --write --linter-enabled=false \
                 --no-errors-on-unmatched "$file_path" 2>&1); then
  fmt_note="Biome could not format $rel_file (left as-is):"$'\n'"$(echo "$fmt_out" | grep -v '━' | grep -v '^[[:space:]]*$' | head -n 8)"
fi

# --- Step 2: lint, report-only ---
errfile=$(mktemp); trap 'rm -f "$errfile"' EXIT
report=$(cd "$pkg_root" && "$biome" lint --reporter=json --no-errors-on-unmatched "$file_path" 2>"$errfile")

if ! echo "$report" | jq -e '.diagnostics' >/dev/null 2>&1; then
  # No JSON at all = Biome didn't get as far as linting (usually a biome.json error).
  emit "Biome couldn't lint $rel_file (configuration error, not a lint result):"$'\n'"$(grep -v '━' "$errfile" | grep -v '^[[:space:]]*$' | head -n 12)"
  exit 0
fi

# .message is a plain string in Biome 2.5; older 2.x printed it as an array of markup
# fragments, so flatten that too. Biome can emit the same parse diagnostic twice: dedupe.
violations=$(echo "$report" | jq -r '.diagnostics[]
  | "\(.location.start.line // 0):\(.location.start.column // 0) \(.severity) \(.message | if type == "array" then map(.content) | join("") else . end) (\(.category))"' \
  | awk '!seen[$0]++')

# A parse error already shows up as a "parse" diagnostic; don't repeat it from the format pass.
echo "$report" | jq -e '[.diagnostics[] | select(.category == "parse")] | length > 0' >/dev/null && fmt_note=""

if [[ -n "$violations" ]]; then
  emit "${fmt_note:+$fmt_note$'\n\n'}Biome findings in $rel_file (after formatting):"$'\n'"$(echo "$violations" | head -n 40)"
elif [[ -n "$fmt_note" ]]; then
  emit "$fmt_note"
fi
exit 0
