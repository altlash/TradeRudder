#!/usr/bin/env bash
# .claude/hooks/protected-file-guard.sh
# PreToolUse (Edit|MultiEdit|Write|NotebookEdit|Bash): hard-block hand-edits to generated
# code, lockfiles, .git internals, and migrations already on origin/main/master.
# Fails CLOSED: a crash or any exit other than 2 would let the edit through. bash 3.2-safe.
set -uo pipefail

journal() { :; }; journal_init() { :; }; NO_WAIT=""   # no-ops unless the run journal is installed
[[ -f "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/run-journal.sh" ]] && source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/run-journal.sh"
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

# --- Migrations: protected only once merged into the shared branch ---
# (git-checked, not a static path block — see "Protected paths" above)
migration_patterns=(
  "src/main/resources/db/migration/"   # Flyway (SQL)
  "src/main/java/db/migration/"        # Flyway (Java-based migrations)
  "src/main/kotlin/db/migration/"      # Flyway (Kotlin-based migrations)
  "src/main/resources/db/changelog/"   # Liquibase (common location)
)

# Master/index changelog files that legitimately get a new line added on
# every migration, even long after they're on main — exempt from the
# git-state check entirely. Extend per project.
migration_index_exceptions=(
  # "src/main/resources/db/changelog/db.changelog-master.xml"
)

# --- Everything else: unconditional, static protection ---
protected_patterns=(
  "target/generated-sources/"               # Maven generated code
  "build/generated/"                        # Gradle generated code
  "gradle.lockfile"                         # Gradle dependency lockfile
  "gradle/wrapper/gradle-wrapper.properties"
  ".mvn/wrapper/maven-wrapper.properties"
  ".git/"                                   # git internals
)

block() {
  journal protected-file-guard blocked "$1"
  echo "$1" >&2
  exit 2
}

check_path() {  # $1 = path as given (absolute or relative to cwd)
  local shown="$1" abs normalized lnorm pattern exception ref
  abs=$(canon_path "$1")
  # Project-relative when inside the project (however the path was spelled), else absolute.
  if [[ "$(lc "$abs")" == "$(lc "$proj_dir")"/* ]]; then normalized="${abs:${#proj_dir}+1}"; else normalized="$abs"; fi
  lnorm=$(lc "$normalized")

  for pattern in "${migration_patterns[@]}"; do
    if [[ "$lnorm" == *"$pattern"* ]]; then
      if (( ${#migration_index_exceptions[@]} )); then
        for exception in "${migration_index_exceptions[@]}"; do
          [[ "$lnorm" == "$(lc "$exception")" ]] && return 0
        done
      fi
      if ref=$(on_shared_branch "$abs"); then
        block "Blocked: '$shown' already exists on ${ref} — CI/CD runs migrations against dev on merge, so treat it as applied. Add a new migration instead of editing this one. See Protected File Guard Hook - Java."
      fi
      return 0  # New, uncommitted, or feature-branch-only — still safe to edit.
    fi
  done

  for pattern in "${protected_patterns[@]}"; do
    if [[ "$lnorm" == *"$pattern"* ]]; then
      block "Blocked: '$shown' matches protected pattern '$pattern' — this file is generated or otherwise unsafe to hand-edit. See Protected File Guard Hook - Java."
    fi
  done
}

case "$tool_name" in
  Edit|MultiEdit|Write)
    file_path="$(jq -r '.tool_input.file_path // empty' <<< "$input")"
    [[ -n "$file_path" ]] && check_path "$file_path" ;;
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
