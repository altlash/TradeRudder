# Installed agentic components

Source: AgenticDevelopment component notes (local copy at ../AgenticDevelopment, read 2026-12-30). Files were extracted from the notes by script. Maturity is the note's own claim: none is `stable`. Review each as you use it.

## Skills

| Folder | Note | Version | Maturity | Adaptation |
|---|---|---|---|---|
| requirements-to-scenarios | Requirements to Scenarios Skill | 1.3 | incubating | none |
| designing-before-building | Design Brainstorm Skill | 1.3 | incubating | none |
| spiking-and-deciding | Spike and Decision Record Skill | 1.3 | incubating | records go to docs/decisions/ instead of docs/adr/ (2 lines) |
| writing-implementation-plans | Implementation Plan Skill | 1.3 | incubating | none (its per-task commit step conflicts with "do not commit unless asked"; commit only on request) |
| test-first-development | Test-Driven Development Skill | 1.4 | incubating | none |
| authoring-cucumber-tests | Cucumber BDD Skill | 1.2 | idea (ready to try) | none |
| executing-plans-inline | Inline Plan Execution Skill | 1.3 | incubating | none |
| reviewing-code-changes | Code Review Skill | 1.4 | incubating | none |
| verifying-before-done | Definition of Done Verifier Skill | 1.3 | incubating | none |
| debugging-by-root-cause | Systematic Debugging Skill | 1.3 | incubating | none |
| looking-up-library-docs | Library Docs Lookup Skill | 1.3 | incubating | none |
| reviewing-designs | Design Review Skill | 1.3 | idea (ready to try) | none |
| threat-modeling-a-change | Lightweight Threat Model Skill | 1.3 | idea (ready to try) | none |
| slicing-work-vertically | Vertical Slice Task Breakdown Skill | 1.5 | incubating | none (optional extra) |
| executing-plans-with-subagents | Subagent-Driven Execution Skill | 1.3 | incubating | none (optional extra) |

## Hooks

All hook scripts were extracted from the notes by script. Maturity is the note's claim: none is `stable`, and none has run in a live Claude Code session (see `docs/kickoff/hook-proof.md` for the scratch-harness proof). Registered in `.claude/settings.json` (notification hook in `settings.local.json`, git-ignored). The SubagentStop test gate is deliberately not registered.

| Hook (installed file) | Maturity | Event | Adaptation |
|---|---|---|---|
| secret-guard-context-entry.sh, secret-guard-write.sh, lib/secret-patterns.sh | incubating | PreToolUse | Added an Alpaca key ID pattern |
| destructive-command-guard.sh | incubating | PreToolUse (Bash) | Wording from another project scrubbed (comments and two messages); rules unchanged |
| protected-file-guard.sh (Java) | idea (ready to try) | PreToolUse | none (works under backend/) |
| protected-file-guard-ts.sh | idea (ready to try) | PreToolUse | `src/api/generated` added to blocked segments |
| overnight-guard.sh, overnight-session-start.sh, journal-cli.sh, lib/run-journal.sh, lib/stop-gate.sh | idea / incubating | PreToolUse, SessionStart | none; inert unless `CLAUDE_OVERNIGHT=1` |
| format-on-edit.sh + fetch-gjf.sh | incubating | PostToolUse | `fetch-gjf.sh` is new (pinned gjf 2.0.0 + sha256) |
| format-and-lint-biome.sh | incubating | PostToolUse | none (the project's own `frontend/biome.json` is used) |
| type-check.sh, test-on-edit.sh | incubating / idea | PostToolUse | none |
| audit-log.sh | incubating | PostToolUse | log moved to `~/.claude/audit-logs/<folder>.log` |
| session-start-context-java.sh, session-start-context-ts.sh | incubating | SessionStart | renamed; read `backend/` and `frontend/` via new `lib/project-roots.sh`; commands print `cd backend && ...` |
| test-gate-java.sh, test-gate-ts.sh | incubating | Stop | renamed; gate names `test-gate-java`, `test-gate-ts`; build in backend/ and frontend/; SubagentStop entry not registered |
| auto-commit-checkpoint.sh | incubating | Stop | none (does nothing until files are tracked) |
| notification-alert.sh | incubating | Notification (local settings) | none |

### Diffs against the note text
Diffs are against the files extracted from the notes (before adaptation). Files without a diff are unchanged.

#### lib/detect-build-tool.sh
```diff
@@ -1,10 +1,13 @@
 #!/usr/bin/env bash
 # .claude/hooks/lib/detect-build-tool.sh — source this; don't run it. bash 3.2-safe.
 # Shared by every Java hook in this set, so build-tool detection and path handling live in ONE place.
+# Adapted: the build lives in backend/ (lib/project-roots.sh), so the default root is that folder.
+source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/project-roots.sh" 2>/dev/null || BACKEND_DIR="."
+java_root() { echo "${CLAUDE_PROJECT_DIR:-.}/$BACKEND_DIR"; }
 
 # detect_build_tool [root] -> "maven", "gradle", or "unknown", from the files at the project root.
 detect_build_tool() {
-  local root="${1:-${CLAUDE_PROJECT_DIR:-.}}"
+  local root="${1:-$(java_root)}"
   if [[ -f "$root/pom.xml" ]]; then
     echo "maven"
   elif [[ -f "$root/build.gradle" || -f "$root/build.gradle.kts" \
@@ -16,8 +19,8 @@
 }
 
 # mvn_cmd / gradle_cmd [root] -> the project's wrapper (./mvnw, ./gradlew) if it has one, else the global binary.
-mvn_cmd()    { local r="${1:-${CLAUDE_PROJECT_DIR:-.}}"; if [[ -x "$r/mvnw" ]]; then echo "$r/mvnw"; else echo mvn; fi; }
-gradle_cmd() { local r="${1:-${CLAUDE_PROJECT_DIR:-.}}"; if [[ -x "$r/gradlew" ]]; then echo "$r/gradlew"; else echo gradle; fi; }
+mvn_cmd()    { local r="${1:-$(java_root)}"; if [[ -x "$r/mvnw" ]]; then echo "$r/mvnw"; else echo mvn; fi; }
+gradle_cmd() { local r="${1:-$(java_root)}"; if [[ -x "$r/gradlew" ]]; then echo "$r/gradlew"; else echo gradle; fi; }
 
 # hook_file_path "$input" -> tool_input.file_path from a hook payload, made absolute (a relative
 # path resolves against the payload's cwd, else the project dir). Empty if there is none.
```

#### session-start-context-java.sh
```diff
@@ -1,5 +1,5 @@
 #!/usr/bin/env bash
-# .claude/hooks/session-start-context.sh
+# .claude/hooks/session-start-context-java.sh (renamed from session-start-context.sh; build lives in backend/)
 set -uo pipefail
 
 proj_dir="${CLAUDE_PROJECT_DIR:-$PWD}"
@@ -7,9 +7,10 @@
 # shellcheck source=/dev/null
 source "$proj_dir/.claude/hooks/lib/detect-build-tool.sh" 2>/dev/null || exit 0
 
-case "$(detect_build_tool "$proj_dir")" in
+root="$(java_root)"
+case "$(detect_build_tool "$root")" in
   maven)
-    mvn=$(mvn_cmd "$proj_dir"); mvn="${mvn#"$proj_dir"/}"
+    mvn=$(mvn_cmd "$root"); mvn="${mvn#"$root"/}"
     [[ "$mvn" == mvnw ]] && mvn=./mvnw
     echo "Build tool: Maven (use $mvn)"
     echo "  $mvn compile"
@@ -17,12 +18,12 @@
     echo "  $mvn -pl <module> -am test   # one module (plus what it depends on) in a multi-module reactor"
     ;;
   gradle)
-    gradle=$(gradle_cmd "$proj_dir"); gradle="${gradle#"$proj_dir"/}"
+    gradle=$(gradle_cmd "$root"); gradle="${gradle#"$root"/}"
     [[ "$gradle" == gradlew ]] && gradle=./gradlew
-    echo "Build tool: Gradle (use $gradle)"
-    echo "  $gradle build"
-    echo "  $gradle test"
-    echo "  $gradle :<module>:test   # one module, e.g. :services:api:test"
+    echo "Build tool: Gradle (run from ${root#"$proj_dir"/}/: cd ${root#"$proj_dir"/} && $gradle)"
+    echo "  cd ${root#"$proj_dir"/} && $gradle build"
+    echo "  cd ${root#"$proj_dir"/} && $gradle test   # needs Docker running (Testcontainers)"
+    echo "  cd ${root#"$proj_dir"/} && $gradle :app:test   # one module (modules: :domain, :app)"
     ;;
   *)
     : # Not a recognized Java project layout — skip the build-tool section entirely.
```

#### test-gate-java.sh
```diff
@@ -1,5 +1,5 @@
 #!/usr/bin/env bash
-# .claude/hooks/test-gate.sh [--baseline]
+# .claude/hooks/test-gate-java.sh [--baseline]   (renamed from test-gate.sh; builds in backend/)
 # Stop / SubagentStop: block finishing while the Maven/Gradle suite (JUnit + Cucumber)
 # has NEW failing tests. --baseline (run by the overnight launcher, not as a hook)
 # records the tests that were already failing, per test case, from the JUnit XML reports.
@@ -27,12 +27,14 @@
 # No stop_hook_active shortcut — lib/stop-gate.sh decides when to give up.
 
 cd "$proj_dir" 2>/dev/null || exit 0
+backend_root="$(java_root)"
+[[ -d "$backend_root" ]] || exit 0
 state_dir="$proj_dir/.claude/hooks/state"; mkdir -p "$state_dir"
 baseline_file="$state_dir/test-gate-baseline-java.txt"
 green_file="$state_dir/test-gate-green-java.fp"
 budget="${TEST_GATE_BUDGET:-540}"   # seconds; keep below the hook's timeout (600)
 
-case "$(detect_build_tool "$proj_dir")" in
+case "$(detect_build_tool "$backend_root")" in
   gradle) test_cmd=("$(gradle_cmd)" test --continue) ;;   # --continue: run every module's tests, not stop at the first red one
   maven)  test_cmd=("$(mvn_cmd)" -B -fae test) ;;         # -fae: fail at end, so every module's tests still run
   *)      exit 0 ;;
@@ -42,7 +44,7 @@
 # don't re-run a multi-minute suite to learn the same thing.
 fp=$(tree_fingerprint)
 if [[ "$mode" == "gate" && -f "$green_file" && "$(cat "$green_file")" == "$fp" ]]; then
-  gate_passed test-gate
+  gate_passed test-gate-java
   exit 0
 fi
 
@@ -50,7 +52,7 @@
 # collect failing test cases from reports written by THIS run.
 marker=$(mktemp); out=$(mktemp); trap 'rm -f "$marker" "$out"' EXIT
 sleep 1   # reports must be strictly newer than the marker on 1-second-resolution filesystems
-"${test_cmd[@]}" > "$out" 2>&1 &
+( cd "$backend_root" && "${test_cmd[@]}" ) > "$out" 2>&1 &
 pid=$!; waited=0
 while kill -0 "$pid" 2>/dev/null; do
   if (( waited >= budget )); then
@@ -87,7 +89,7 @@
 
 if [[ $code -eq 0 ]]; then
   echo "$fp" > "$green_file"
-  gate_passed test-gate
+  gate_passed test-gate-java
   exit 0
 fi
 rm -f "$green_file"
@@ -109,7 +111,7 @@
   summary="$(echo "$failing" | wc -l | tr -d ' ') failing test(s): $(echo "$failing" | head -n 5 | paste -sd, -)"
 fi
 
-if gate_should_block test-gate "$summary"; then
+if gate_should_block test-gate-java "$summary"; then
   {
     echo "Test gate failed — $summary"
     [[ -n "$new" ]] && { echo "Failing tests:"; echo "$new" | head -n 20; }
```

#### test-gate-ts.sh
```diff
@@ -1,5 +1,5 @@
 #!/usr/bin/env bash
-# .claude/hooks/test-gate.sh [--full | --baseline]
+# .claude/hooks/test-gate-ts.sh [--full | --baseline]   (renamed from test-gate.sh; builds in frontend/)
 # Stop / SubagentStop: block finishing while typecheck or tests are red.
 # Default    = only workspaces changed vs origin/main plus their dependents.
 # --full     = every workspace, plus the test:int integration suites.
@@ -31,7 +31,7 @@
 journal_init "$input"
 # Retry/give-up state is per gate name: keep the SubagentStop --full gate separate, so a
 # --full give-up (e.g. test:int with Postgres down) can't switch off the scoped Stop gate.
-gate_name="test-gate"; [[ "$mode" == "full" ]] && gate_name="test-gate-full"
+gate_name="test-gate-ts"; [[ "$mode" == "full" ]] && gate_name="test-gate-ts-full"
 
 # --- Time budget ---
 # Claude Code kills a hook at its timeout, and a killed Stop hook is a non-blocking error:
@@ -62,8 +62,10 @@
 [[ "${SKIP_TEST_GATE:-}" == "1" ]] && exit 0
 
 proj_dir="${CLAUDE_PROJECT_DIR:-.}"
+source "$proj_dir/.claude/hooks/lib/project-roots.sh" 2>/dev/null || FRONTEND_DIR="."
+ts_dir="$proj_dir/$FRONTEND_DIR"
 cd "$proj_dir" 2>/dev/null || exit 0
-[[ -f package.json ]] || exit 0
+[[ -f "$ts_dir/package.json" ]] || exit 0
 export FORCE_COLOR=0 NO_COLOR=1 CI=true   # non-interactive: no watch mode, no color codes
 
 
@@ -98,6 +100,9 @@
   exit 0   # Nothing differs from the shared branch — nothing to gate.
 fi
 
+# From here on the work happens in the frontend project; git and state above used the repo root.
+cd "$ts_dir" 2>/dev/null || exit 0
+proj_dir="$ts_dir"
 pm=$(detect_package_manager "$proj_dir"); [[ "$pm" == "unknown" ]] && pm="npm"
 runner=$(detect_task_runner "$proj_dir")
 
```

#### session-start-context-ts.sh
```diff
@@ -1,28 +1,30 @@
 #!/usr/bin/env bash
-# .claude/hooks/session-start-context.sh
+# .claude/hooks/session-start-context-ts.sh (renamed from session-start-context.sh; the project is in frontend/)
 set -uo pipefail
 
 source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/detect-package-manager.sh"
 
-cd "$CLAUDE_PROJECT_DIR" 2>/dev/null || exit 0
+source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/project-roots.sh" 2>/dev/null || FRONTEND_DIR="."
+ts_dir="${CLAUDE_PROJECT_DIR:-.}/$FRONTEND_DIR"
+cd "$ts_dir" 2>/dev/null || exit 0
 [[ -f package.json ]] || exit 0   # Not a JS/TS project — say nothing.
 
 # --- Package manager ---
-pm=$(detect_package_manager "$CLAUDE_PROJECT_DIR")
+pm=$(detect_package_manager "$ts_dir")
 if [[ "$pm" == "unknown" ]]; then
   echo "Package manager: not determined (no packageManager field, no lockfile) — ask before installing anything."
 else
-  echo "Package manager: $pm — use '$pm install', '$pm run test', '$pm run typecheck'. Don't use any other package manager in this repo."
+  echo "Package manager: $pm — run from $FRONTEND_DIR/: 'cd $FRONTEND_DIR && $pm install', '$pm run test', '$pm run typecheck'. Don't use any other package manager in this repo."
 fi
 
-lockfiles=$(list_lockfiles "$CLAUDE_PROJECT_DIR")
+lockfiles=$(list_lockfiles "$ts_dir")
 if (( $(wc -w <<< "$lockfiles") > 1 )); then
   echo "Warning: more than one lockfile ($lockfiles) — one was probably created by the wrong tool. Don't add to it; flag it to the maintainer."
 fi
 
 # --- Layout: workspaces and what each one is ---
-runner=$(detect_task_runner "$CLAUDE_PROJECT_DIR")
-workspaces=$(list_workspaces "$CLAUDE_PROJECT_DIR")
+runner=$(detect_task_runner "$ts_dir")
+workspaces=$(list_workspaces "$ts_dir")
 if [[ -n "$workspaces" ]]; then
   parts=(); count=0; total=$(wc -l <<< "$workspaces" | tr -d ' ')
   while IFS= read -r ws; do
```

#### protected-file-guard-ts.sh
```diff
@@ -144,7 +144,7 @@
   esac
 
   # --- 3. Installed dependencies and build output (always tool-owned) ---
-  for seg in node_modules __generated__ .expo .turbo ios/pods ios/build android/app/build android/build android/.gradle coverage; do
+  for seg in node_modules src/api/generated __generated__ .expo .turbo ios/pods ios/build android/app/build android/build android/.gradle coverage; do
     [[ "/$lrel" == */"$seg"/* ]] && block "under '$seg/', which is installed, generated, or build output. It gets regenerated, so hand edits are lost."
   done
   # dist/, build/, out/ are sometimes real source folders — only block them when gitignored.
```

#### destructive-command-guard.sh
```diff
@@ -246,7 +246,7 @@
     allow_risky "eas update to '${target:-default branch}' (non-production OTA update)"
   fi
 
-  # --- Redis: FLUSHALL / FLUSHDB (sessions + BullMQ queues, incl. unprocessed IAP webhooks) ---
+  # --- Redis: FLUSHALL / FLUSHDB (wipes cached state and job queues) ---
   if has '\bredis-cli\b' && has '\bflush(all|db)\b'; then
     local host="" uri=""
     for (( j = 0; j < n; j++ )); do
@@ -257,7 +257,7 @@
     done
     [[ -z "$host" && -n "$uri" ]] && host=$(url_host "$uri")
     [[ -z "$host" && -n "$uri" ]] && host="$uri"          # unreadable URI: judge the raw string
-    by_target "$host" "redis FLUSHALL/FLUSHDB (wipes sessions and the BullMQ job queues)"
+    by_target "$host" "redis FLUSHALL/FLUSHDB (wipes all cached state and job queues)"
   fi
 
   # --- Postgres: DROP / TRUNCATE via psql, dropdb ---
@@ -295,7 +295,7 @@
     done <<< "$urls"
   fi
 
-  # --- AWS: deletes that remove data, the sticker CDN, or running infrastructure ---
+  # --- AWS: deletes that remove data, content delivery, or running infrastructure ---
   # Global options may come first (aws --profile prod s3 rb …). Any delete-*/terminate-*/
   # remove-*/purge-*/deregister-* operation counts, plus the s3 high-level deletes.
   if find_word aws >/dev/null && { has '\bs3[[:space:]]+rm\b.*--recursive\b|\bs3[[:space:]]+sync\b.*--delete\b|\bs3[[:space:]]+rb\b' \
```

#### audit-log.sh
```diff
@@ -13,7 +13,7 @@
 session_id=$(printf '%s' "$input" | jq -r '.session_id // "unknown"')
 timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
 
-log_file="${CLAUDE_PROJECT_DIR:-.}/.claude/audit.log"
+log_file="${CLAUDE_AUDIT_LOG_DIR:-$HOME/.claude/audit-logs}/$(basename "${CLAUDE_PROJECT_DIR:-$PWD}").log"   # adapted: outside the repo
 mkdir -p "$(dirname "$log_file")"
 
 # Build the log line with jq rather than string concatenation, so a
```

#### lib/secret-patterns.sh
```diff
@@ -16,6 +16,7 @@
   "Stripe Live Key|(sk|rk)_live_[0-9a-zA-Z]{24,}"
   "OpenAI/Anthropic-style API Key|(^|[^A-Za-z0-9_-])sk-(ant-[a-z0-9]+-|proj-|svcacct-|admin-)?[A-Za-z0-9_-]{20,}"
   "Private Key Block|-----BEGIN ([A-Z0-9]+ )*PRIVATE KEY( BLOCK)?-----"
+  "Alpaca API Key ID (paper or live)|(^|[^A-Za-z0-9])(PK|AK)[0-9A-Z]{18}([^A-Za-z0-9]|$)"
   "JWT|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"
 )
 
```

Support files extracted with the hooks and not listed above: `lib/junit-failures.py` (used by test-gate-java.sh), `lib/stop-gate.sh`, `lib/detect-package-manager.sh`. The google-java-format jar is downloaded by `fetch-gjf.sh`, not extracted.

New files with no counterpart in the notes: lib/project-roots.sh, fetch-gjf.sh.
