#!/usr/bin/env bash
# .claude/hooks/session-start-context-java.sh (renamed from session-start-context.sh; build lives in backend/)
set -uo pipefail

proj_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
cd "$proj_dir" 2>/dev/null || exit 0
# shellcheck source=/dev/null
source "$proj_dir/.claude/hooks/lib/detect-build-tool.sh" 2>/dev/null || exit 0

root="$(java_root)"
case "$(detect_build_tool "$root")" in
  maven)
    mvn=$(mvn_cmd "$root"); mvn="${mvn#"$root"/}"
    [[ "$mvn" == mvnw ]] && mvn=./mvnw
    echo "Build tool: Maven (use $mvn)"
    echo "  $mvn compile"
    echo "  $mvn test"
    echo "  $mvn -pl <module> -am test   # one module (plus what it depends on) in a multi-module reactor"
    ;;
  gradle)
    gradle=$(gradle_cmd "$root"); gradle="${gradle#"$root"/}"
    [[ "$gradle" == gradlew ]] && gradle=./gradlew
    echo "Build tool: Gradle (run from ${root#"$proj_dir"/}/: cd ${root#"$proj_dir"/} && $gradle)"
    echo "  cd ${root#"$proj_dir"/} && $gradle build"
    echo "  cd ${root#"$proj_dir"/} && $gradle test   # needs Docker running (Testcontainers)"
    echo "  cd ${root#"$proj_dir"/} && $gradle :app:test   # one module (modules: :domain, :app)"
    ;;
  *)
    : # Not a recognized Java project layout — skip the build-tool section entirely.
    ;;
esac

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git branch --show-current 2>/dev/null)
  [[ -n "$branch" ]] || branch="detached at $(git rev-parse --short HEAD 2>/dev/null)"
  changed=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  echo "Git branch: $branch ($changed uncommitted file(s))"
fi

exit 0
