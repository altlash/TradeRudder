#!/usr/bin/env bash
# .claude/hooks/lib/detect-build-tool.sh — source this; don't run it. bash 3.2-safe.
# Shared by every Java hook in this set, so build-tool detection and path handling live in ONE place.
# Adapted: the build lives in backend/ (lib/project-roots.sh), so the default root is that folder.
source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/project-roots.sh" 2>/dev/null || BACKEND_DIR="."
java_root() { echo "${CLAUDE_PROJECT_DIR:-.}/$BACKEND_DIR"; }

# detect_build_tool [root] -> "maven", "gradle", or "unknown", from the files at the project root.
detect_build_tool() {
  local root="${1:-$(java_root)}"
  if [[ -f "$root/pom.xml" ]]; then
    echo "maven"
  elif [[ -f "$root/build.gradle" || -f "$root/build.gradle.kts" \
       || -f "$root/settings.gradle" || -f "$root/settings.gradle.kts" ]]; then
    echo "gradle"
  else
    echo "unknown"
  fi
}

# mvn_cmd / gradle_cmd [root] -> the project's wrapper (./mvnw, ./gradlew) if it has one, else the global binary.
mvn_cmd()    { local r="${1:-$(java_root)}"; if [[ -x "$r/mvnw" ]]; then echo "$r/mvnw"; else echo mvn; fi; }
gradle_cmd() { local r="${1:-$(java_root)}"; if [[ -x "$r/gradlew" ]]; then echo "$r/gradlew"; else echo gradle; fi; }

# hook_file_path "$input" -> tool_input.file_path from a hook payload, made absolute (a relative
# path resolves against the payload's cwd, else the project dir). Empty if there is none.
hook_file_path() {
  local f base
  f=$(printf '%s' "$1" | jq -r '.tool_input.file_path // empty' 2>/dev/null) || return 0
  [[ -z "$f" ]] && return 0
  if [[ "$f" != /* ]]; then
    base=$(printf '%s' "$1" | jq -r '.cwd // empty' 2>/dev/null)
    f="${base:-${CLAUDE_PROJECT_DIR:-$PWD}}/$f"
  fi
  echo "$f"
}

# java_module <path relative to the project root> -> the module dir that owns it ("" = root
# module), i.e. everything before the first /src/. Returns 1 if the file isn't under a src/ tree.
java_module() {
  case "$1" in
    src/*)   echo "" ;;
    */src/*) echo "${1%%/src/*}" ;;
    *)       return 1 ;;
  esac
}

# gradle_path <module dir> -> Gradle project path (services/api -> :services:api; "" -> "", the root).
# Assumes the default layout where the project path mirrors the directory.
gradle_path() { [[ -n "$1" ]] && echo ":${1//\//:}"; return 0; }
