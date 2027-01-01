#!/usr/bin/env bash
# .claude/hooks/protected-file-guard-ts.sh
# PreToolUse (Edit|MultiEdit|Write|NotebookEdit|Bash): hard-block hand-edits to files a tool owns.
# Unconditional: git internals, lockfiles, installed/build output, @generated files,
# generated native folders. Git-aware: migrations, once they exist on origin/main.
# Fails CLOSED: a crash or any exit other than 2 would let the edit through. bash 3.2-safe.
set -uo pipefail

journal() { :; }; journal_init() { :; }; NO_WAIT=""   # no-ops unless the run journal is installed
detect_package_manager() { echo unknown; }; find_package_root() { return 1; }
lib="${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib"
[[ -f "$lib/detect-package-manager.sh" ]] && source "$lib/detect-package-manager.sh"
[[ -f "$lib/run-journal.sh" ]] && source "$lib/run-journal.sh"
fail_closed() { echo "Blocked: protected-file-guard couldn't check this ($1), so it wasn't done. $NO_WAIT" >&2; exit 2; }
command -v jq >/dev/null 2>&1 || fail_closed "jq is not installed"

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<< "$input" 2>/dev/null)" || fail_closed "unreadable hook input"
cwd="$(jq -r '.cwd // empty' <<< "$input")"; [[ -n "$cwd" ]] || cwd="$PWD"
journal_init "$input"
proj_dir="$(cd "${CLAUDE_PROJECT_DIR:-$cwd}" 2>/dev/null && pwd -P)" || proj_dir="${CLAUDE_PROJECT_DIR:-$cwd}"

# ---------------------------------------------------------------------------------
# Path helpers. Paths are resolved (.., symlinks, a symlinked project dir) and compared
# lower-cased, because macOS file systems are case-insensitive: .GIT/config is .git/config.
# ---------------------------------------------------------------------------------
lc() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# Absolute, symlink-free path with . and .. resolved; works for files that don't exist yet.
canon_path() {
  local p="$1" dir rest="" out seg k=0 link parts
  [[ "$p" == /* ]] || p="$cwd/$p"
  while [[ -L "$p" && $k -lt 20 ]]; do          # Write/Edit write through a symlink
    link=$(readlink "$p"); k=$((k + 1))
    if [[ "$link" == /* ]]; then p="$link"; else p="$(dirname "$p")/$link"; fi
  done
  dir="$p"
  while [[ ! -d "$dir" ]]; do rest="/$(basename "$dir")$rest"; dir=$(dirname "$dir"); done
  out=$(cd "$dir" 2>/dev/null && pwd -P) || out="$dir"
  out="${out%/}"
  if [[ -n "$rest" ]]; then
    parts=(); IFS=/ read -ra parts <<< "${rest#/}"
    for (( k = 0; k < ${#parts[@]}; k++ )); do
      seg="${parts[k]}"
      case "$seg" in ''|.) ;; ..) out="${out%/*}" ;; *) out="$out/$seg" ;; esac
    done
  fi
  printf '%s\n' "${out:-/}"
}

# Prints the ref (origin/main or origin/master) that already contains this file, if any.
# Uses the file's own repo, so it works when the project dir is a subfolder of the repo.
on_shared_branch() {
  local abs="$1" dir top path ref
  dir=$(dirname "$abs"); while [[ ! -d "$dir" ]]; do dir=$(dirname "$dir"); done
  top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || return 1
  top=$(cd "$top" && pwd -P) || return 1
  [[ "$(lc "$abs")" == "$(lc "$top")"/* ]] || return 1
  path="${abs:${#top}+1}"
  for ref in origin/main origin/master; do
    git -C "$top" rev-parse --verify -q "$ref" >/dev/null 2>&1 || continue
    git -C "$top" ls-tree -r -z --name-only --full-tree "$ref" 2>/dev/null | tr '\0' '\n' \
      | grep -qixF -- "$path" && { echo "$ref"; return 0; }
    return 1
  done
  return 1
}

# Files a shell command would write or move away: > / >> targets, tee, sed/perl -i,
# cp/mv/install/ln/rsync destinations, mv sources, dd of=, truncate. Running a tool
# (./gradlew --write-locks, mvn, git) isn't a hand edit and isn't listed.
bash_write_targets() {
  local part tok toks n i j c cmd last inplace
  while IFS= read -r part; do
    toks=(); n=0
    while IFS= read -r tok; do toks[n]="$tok"; n=$((n + 1)); done \
      < <(printf '%s\n' "$part" | sed -E 's/[0-9]*>+/ > /g' | xargs -n1 printf '%s\n' 2>/dev/null)
    (( n )) || continue
    c=0; cmd=""
    for (( i = 0; i < n; i++ )); do
      if [[ "${toks[i]}" == ">" ]]; then
        tok="${toks[i+1]:-}"; [[ -n "$tok" && "$tok" != \&* ]] && echo "$tok"
      fi
    done
    while (( c < n )); do case "${toks[c]}" in *=*|sudo|command|env|nice|time) c=$((c + 1)) ;; *) break ;; esac; done
    (( c < n )) && cmd="${toks[c]##*/}"
    case "$cmd" in
      tee)
        for (( j = c + 1; j < n; j++ )); do [[ "${toks[j]}" == ">" ]] && break; [[ "${toks[j]}" == -* ]] || echo "${toks[j]}"; done ;;
      sed|gsed|perl|ruby)
        inplace=0
        for (( j = c + 1; j < n; j++ )); do case "${toks[j]}" in --in-place*|-i*|-[a-zA-Z]*i*) inplace=1 ;; esac; done
        (( inplace )) && for (( j = c + 1; j < n; j++ )); do
          [[ "${toks[j]}" == ">" ]] && break
          [[ "${toks[j]}" != -* && -f "${toks[j]}" || "${toks[j]}" != -* && -f "$cwd/${toks[j]}" ]] && echo "${toks[j]}"
        done ;;
      cp|mv|install|ln|rsync|gcp|gmv)
        last=""
        for (( j = c + 1; j < n; j++ )); do [[ "${toks[j]}" == ">" ]] && break; [[ "${toks[j]}" == -* ]] || last="${toks[j]}"; done
        [[ -n "$last" ]] && echo "$last"
        for (( j = c + 1; j < n; j++ )); do
          tok="${toks[j]}"; [[ "$tok" == ">" ]] && break; [[ "$tok" == -* || "$tok" == "$last" ]] && continue
          [[ "$cmd" == mv || "$cmd" == gmv ]] && echo "$tok"                    # mv removes its sources
          [[ "$last" == */ || -d "$last" || -d "$cwd/$last" ]] && echo "${last%/}/${tok##*/}"
        done ;;
      dd) for (( j = c + 1; j < n; j++ )); do [[ "${toks[j]}" == of=* ]] && echo "${toks[j]#of=}"; done ;;
      truncate) for (( j = c + 1; j < n; j++ )); do [[ "${toks[j]}" == -* ]] || echo "${toks[j]}"; done ;;
    esac
  done < <(printf '%s\n' "$1" | tr ';&|()' '\n\n\n\n\n')
}

block() {
  journal protected-file-guard blocked "'$rel' — $1"
  echo "Blocked: '$rel' — $1 See Protected File Guard Hook - TypeScript." >&2
  exit 2
}
in_git() { git -C "$proj_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; }
ignored() { in_git && git -C "$proj_dir" check-ignore -q --no-index "$rel" 2>/dev/null; }

check_path() {  # $1 = path as given; $2 = content a Write is about to create (may be empty)
  local abs lrel seg pm pkg head_lines is_migration ref
  abs=$(canon_path "$1")
  # Project-relative, so every pattern below matches however the path was spelled
  # (../, a symlinked project dir, different case on macOS). Outside: not this hook's business.
  [[ "$(lc "$abs")" == "$(lc "$proj_dir")"/* ]] || return 0
  rel="${abs:${#proj_dir}+1}"
  lrel=$(lc "$rel")

  # --- 1. git internals ---
  [[ "/$lrel" == */.git/* ]] && block "git internals. Operate on the repo with git commands."

  # --- 2. Lockfiles: change them by running the tool, never by hand ---
  # (Running 'pnpm add' via Bash still updates them normally: only hand edits are blocked.)
  case "${lrel##*/}" in
    package-lock.json|npm-shrinkwrap.json|pnpm-lock.yaml|yarn.lock|bun.lock|bun.lockb)
      pm=$(detect_package_manager "$proj_dir")
      block "lockfile. Change it by running the package manager (${pm/unknown/npm} add / remove / up), not by editing it." ;;
    podfile.lock)
      block "CocoaPods lockfile. Change it with 'pod install' / 'pod update'." ;;
    migration_lock.toml)
      block "written by Prisma Migrate. Never edit it by hand." ;;
    .graphql-breaking-allow)
      block "the GraphQL breaking-change allowlist is a human decision. Record the request with: bash .claude/hooks/journal-cli.sh needs-you \"GraphQL: <change> because <reason>\" and keep the schema additive." ;;
  esac

  # --- 3. Installed dependencies and build output (always tool-owned) ---
  for seg in node_modules src/api/generated __generated__ .expo .turbo ios/pods ios/build android/app/build android/build android/.gradle coverage; do
    [[ "/$lrel" == */"$seg"/* ]] && block "under '$seg/', which is installed, generated, or build output. It gets regenerated, so hand edits are lost."
  done
  # dist/, build/, out/ are sometimes real source folders — only block them when gitignored.
  for seg in dist build out; do
    [[ "/$lrel" == */"$seg"/* ]] && ignored && block "gitignored build output under '$seg/'. Change the source and rebuild."
  done

  # --- 4. Generated files, by header (graphql-codegen, Prisma, protobuf, ...) ---
  # Existing file: its first lines. New file (Write): the content about to be written.
  if [[ -f "$abs" ]]; then
    head_lines=$(head -n 5 "$abs" 2>/dev/null)
  else
    head_lines=$(printf '%s\n' "${2:-}" | head -n 5)
  fi
  if grep -q '@generated' <<< "$head_lines"; then
    block "generated file (its header says @generated). Regenerate it (e.g. run codegen) instead of editing it."
  fi

  # --- 5. Generated native folders (Expo prebuild / CNG) ---
  # ios/ or android/ that git ignores are generated: by 'expo prebuild' in a CNG project,
  # or by the build. In bare RN they're committed and editable, so they pass.
  if [[ "/$lrel" == */ios/* || "/$lrel" == */android/* ]] && ignored; then
    pkg=$(find_package_root "$abs" 2>/dev/null || echo "$proj_dir")
    if jq -e '[(.dependencies // {}), (.devDependencies // {})] | add | has("expo")' "$pkg/package.json" >/dev/null 2>&1; then
      block "generated by 'expo prebuild' (ios/ and android/ are gitignored, so this is a CNG project). Change app.json / app.config.* or a config plugin, then re-run prebuild."
    fi
    block "gitignored native output. Change the source, not the build product."
  fi

  # --- 6. Drizzle's own metadata is always generated ---
  [[ "/$lrel" == */drizzle/meta/* ]] && block "drizzle-kit metadata (journal/snapshots). It's written by 'drizzle-kit generate', never by hand."

  # --- 7. Migrations: protected only once they're on the shared branch ---
  # Any .sql/.ts/.js file under a migrations/ folder (node-pg-migrate, Knex, Kysely,
  # TypeORM, Prisma's prisma/migrations/), or a .sql file directly in drizzle/.
  is_migration=false
  if [[ "/$lrel" == */migrations/* ]]; then
    case "$lrel" in *.sql|*.ts|*.js|*.mjs|*.cjs|*.mts|*.cts) is_migration=true ;; esac
  fi
  [[ "/$lrel" =~ /drizzle/[^/]+\.sql$ ]] && is_migration=true

  if [[ "$is_migration" == true ]] && ref=$(on_shared_branch "$abs"); then
    block "migration already on ${ref}. CI/CD runs it against dev on merge, so treat it as applied. Write a new migration instead."
  fi
  return 0
}

rel=""
case "$tool_name" in
  Edit|MultiEdit)
    file_path="$(jq -r '.tool_input.file_path // empty' <<< "$input")"
    [[ -n "$file_path" ]] && check_path "$file_path" ;;
  Write)
    file_path="$(jq -r '.tool_input.file_path // empty' <<< "$input")"
    [[ -n "$file_path" ]] && check_path "$file_path" "$(jq -r '.tool_input.content // empty' <<< "$input")" ;;
  NotebookEdit)
    file_path="$(jq -r '.tool_input.notebook_path // empty' <<< "$input")"
    [[ -n "$file_path" ]] && check_path "$file_path" ;;
  Bash)
    command="$(jq -r '.tool_input.command // empty' <<< "$input")"
    while IFS= read -r target; do
      [[ -n "$target" ]] && check_path "$target"
    done < <(bash_write_targets "$command") ;;
esac

exit 0
