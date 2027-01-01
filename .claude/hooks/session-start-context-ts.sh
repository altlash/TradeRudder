#!/usr/bin/env bash
# .claude/hooks/session-start-context-ts.sh (renamed from session-start-context.sh; the project is in frontend/)
set -uo pipefail

source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/detect-package-manager.sh"

source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/project-roots.sh" 2>/dev/null || FRONTEND_DIR="."
ts_dir="${CLAUDE_PROJECT_DIR:-.}/$FRONTEND_DIR"
cd "$ts_dir" 2>/dev/null || exit 0
[[ -f package.json ]] || exit 0   # Not a JS/TS project — say nothing.

# --- Package manager ---
pm=$(detect_package_manager "$ts_dir")
if [[ "$pm" == "unknown" ]]; then
  echo "Package manager: not determined (no packageManager field, no lockfile) — ask before installing anything."
else
  echo "Package manager: $pm — run from $FRONTEND_DIR/: 'cd $FRONTEND_DIR && $pm install', '$pm run test', '$pm run typecheck'. Don't use any other package manager in this repo."
fi

lockfiles=$(list_lockfiles "$ts_dir")
if (( $(wc -w <<< "$lockfiles") > 1 )); then
  echo "Warning: more than one lockfile ($lockfiles) — one was probably created by the wrong tool. Don't add to it; flag it to the maintainer."
fi

# --- Layout: workspaces and what each one is ---
runner=$(detect_task_runner "$ts_dir")
workspaces=$(list_workspaces "$ts_dir")
if [[ -n "$workspaces" ]]; then
  parts=(); count=0; total=$(wc -l <<< "$workspaces" | tr -d ' ')
  while IFS= read -r ws; do
    (( count++ < 6 )) && parts+=("$ws ($(classify_package "$ws/package.json"))")
  done <<< "$workspaces"
  line=$(printf '%s · ' "${parts[@]}"); line="${line% · }"
  (( total > 6 )) && line="$line · +$((total - 6)) more"
  echo "Workspaces [$runner]: $line"
else
  echo "Layout: single package ($(classify_package package.json))"
fi

# --- Node version vs the pinned one (only printed when they differ) ---
pinned=""
for f in .nvmrc .node-version; do
  [[ -f "$f" ]] && { pinned=$(head -n1 "$f" | tr -d '[:space:]v'); break; }
done
if [[ "$pinned" =~ ^[0-9]+ ]]; then
  want="${BASH_REMATCH[0]}"
  have=$(node -v 2>/dev/null | sed -E 's/^v([0-9]+).*/\1/')
  if [[ -z "$have" ]]; then
    echo "Node: repo pins $pinned but node isn't on PATH."
  elif [[ "$have" != "$want" ]]; then
    echo "Node: repo pins $pinned but this shell has $(node -v) — switch versions before installing or building."
  fi
fi

# --- iOS Pods drift (same check CocoaPods' own Xcode build phase runs) ---
for dir in . $workspaces; do
  lock="$dir/ios/Podfile.lock"
  [[ -f "$lock" ]] || continue
  if [[ ! -f "$dir/ios/Pods/Manifest.lock" ]]; then
    echo "iOS Pods not installed in ${dir#./} — run 'cd ${dir#./}/ios && pod install' before an iOS build."
  elif ! cmp -s "$lock" "$dir/ios/Pods/Manifest.lock"; then
    echo "iOS Pods out of date in ${dir#./} — Podfile.lock and Pods/Manifest.lock differ; run pod install before an iOS build."
  fi
done

# --- Git ---
branch=$(git branch --show-current 2>/dev/null || true)
if [[ -n "$branch" ]]; then
  changed=$(git status --short 2>/dev/null | wc -l | tr -d ' ')
  echo "Git branch: $branch ($changed uncommitted file(s))"
fi

exit 0
