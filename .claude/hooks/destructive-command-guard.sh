#!/usr/bin/env bash
# .claude/hooks/destructive-command-guard.sh
# PreToolUse (Bash): block destructive / irreversible commands before they run.
# Built to never wait on a human (unattended overnight runs):
#   deny          (exit 2) — irreversible, or aimed at production. Journaled.
#   allow + log   (exit 0) — destructive but NOT production (staging, dev, unknown
#                            targets). Runs, and is journaled for the morning report.
#   pass          (exit 0) — local dev targets and everything non-destructive.
# Fails CLOSED: if it can't read its input or its tools are missing, it denies.
# (A crash or a non-2 exit would let the command run.) bash 3.2 / BSD-safe.
set -uo pipefail

journal() { :; }; NO_WAIT=""
[[ -f "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/run-journal.sh" ]] && source "${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/lib/run-journal.sh"

fail_closed() {
  echo "Blocked: destructive-command-guard couldn't check this command ($1), so it wasn't run. $NO_WAIT" >&2
  exit 2
}
command -v jq >/dev/null 2>&1 || fail_closed "jq is not installed"
# Every rule below relies on \b in grep -E; refuse to run blind if this grep lacks it.
{ grep -qE '\bab\b' <<< 'x ab y' && ! grep -qE '\bab\b' <<< 'xaby'; } 2>/dev/null \
  || fail_closed "this grep doesn't support \\b"

input="$(cat)"
command="$(jq -r '.tool_input.command // empty' <<< "$input" 2>/dev/null)" || fail_closed "unreadable hook input"
cwd="$(jq -r '.cwd // empty' <<< "$input" 2>/dev/null)"
declare -F journal_init >/dev/null && journal_init "$input"
proj_dir="${CLAUDE_PROJECT_DIR:-${cwd:-.}}"

[[ -z "$command" ]] && exit 0

# Journal entries go to the morning report and Slack: never copy credentials into them.
redact() {
  sed -E 's#(://)[^/@[:space:]]*@#\1***@#g
          s#([A-Z_]*(PASSWORD|PASSWD|TOKEN|SECRET|_KEY)[A-Z_]*=)[^[:space:]]+#\1***#g
          s#(redis-cli[^|;&]*[[:space:]](-a|--pass))[= ]+[^[:space:]]+#\1 ***#g' <<< "${1:0:300}"
}
deny() {
  journal destructive-guard blocked "$1 — command: $(redact "$command")"
  echo "$1 $NO_WAIT" >&2
  exit 2
}
# Destructive but not production: allowed. Checking continues, because a later part
# of a compound command (a && b) may still be denied; the log entries are only
# written once the whole command has been judged.
risky=""
allow_risky() { risky="${risky}${risky:+ | }$1"; }

# What counts as production: a whole word like prod / production / prd / live in a
# branch, channel, profile, bucket, host, var-file or directory. Override per project.
PROD_RE="${DESTRUCTIVE_GUARD_PROD_PATTERN:-(^|[^[:alnum:]])(prod|production|prd|live)([^[:alnum:]]|$)}"
LOCAL_RE='^(localhost|127\.0\.0\.1|::1|\[::1\]|0\.0\.0\.0|host\.docker\.internal)$'
is_prod()  { grep -qiE "$PROD_RE" <<< "$1"; }
is_local() { grep -qiE "$LOCAL_RE" <<< "$1"; }
has()      { grep -qiE -e "$1" <<< "$seg"; }      # matches within the current command part

# Host from a URL like postgres://user:pw@host:5432/db or redis://:pw@host:6379
# (no sed 'I' flag: BSD sed on macOS rejects it, which used to make every URL look local)
url_host() { sed -nE 's#^[^:]*["'\'']?([A-Za-z][A-Za-z0-9+.-]*)://([^@/]*@)?(\[[^]]+\]|[^:/?"'\'']+).*#\3#p' <<< "$1" | head -n1; }

# Decide for a network target: local -> pass, prod -> deny, anything else -> allow + log.
by_target() {  # $1 = host (may be empty = local default), $2 = label
  local host="$1" label="$2"
  if [[ -z "$host" ]] || is_local "$host"; then return 0; fi
  is_prod "$host" && deny "Blocked: $label against '$host', which looks like production."
  allow_risky "$label against '$host' (non-production)"
}

# DATABASE_URL values in play: inline in the command, the environment, or the project's .env files.
database_urls() {
  local urls
  urls=$(grep -oE 'DATABASE_URL=[^[:space:]]+' <<< "$seg" | cut -d= -f2-)
  [[ -z "$urls" && -n "${DATABASE_URL:-}" ]] && urls="$DATABASE_URL"
  if [[ -z "$urls" ]]; then
    urls=$(find "$proj_dir" -maxdepth 3 -name '.env*' -not -name '*.example' -not -name '*.sample' \
             -not -name '*.template' -not -path '*/node_modules/*' -type f -exec \
             grep -hE '^[[:space:]]*(export[[:space:]]+)?DATABASE_URL[[:space:]]*=' {} + 2>/dev/null \
           | sed -E 's/^[^=]*=[[:space:]]*//')
  fi
  tr -d "\"'" <<< "$urls"
}

# A URL whose host can't be read is judged on the whole string, never assumed local.
judge_url() {  # $1 = url, $2 = label
  local h; h=$(url_host "$1")
  if [[ -n "$h" ]]; then by_target "$h" "$2"
  elif is_prod "$1"; then deny "Blocked: $2 against a DATABASE_URL that looks like production."
  else allow_risky "$2 against a DATABASE_URL whose host couldn't be read"; fi
}

# Path arguments that make 'rm -r' catastrophic: /, /*, a top-level dir, ~, $HOME, the
# project itself, ., .., ../.., *, and "$VAR/" or "$VAR/*" (an unset VAR makes that "/").
BROAD_RE='^(/+\*?|/[^/]+/?|/(Users|home)/[^/]+/?\*?|~/?\*?|\$\{?(HOME|PWD|CLAUDE_PROJECT_DIR)\}?/?\*?|\.{1,2}/?\*?|\.\*|\*|(\.\./)+(\.\.)?/?\*?|\$\{?[A-Za-z_][A-Za-z0-9_]*\}?/\*?)$'

# ---------------------------------------------------------------------------------
# Judge each part of the command separately. Quotes and backslashes are dropped first,
# so  "rm" -rf "/",  \rm,  bash -c "rm -rf /"  and  sh -c "$(…)"  read like the plain
# command; then the string is split on ; && || & newlines ( ) and backticks. Pipes stay
# inside a part (echo FLUSHALL | redis-cli … is one part), spaced out as a '|' word.
# ---------------------------------------------------------------------------------
norm=$(tr -d "\"'\\\\" <<< "$command" | sed 's/||/;/g; s/|/ | /g' | tr ';&()`' '\n\n\n\n\n')
current_branch="$(git -C "${cwd:-.}" branch --show-current 2>/dev/null || true)"

# index of the first word whose basename is one of $@ (handles sudo, env X=1, command, /bin/rm)
find_word() {
  local k=0 b name
  while (( k < n )); do b="${w[k]##*/}"; for name in "$@"; do [[ "$b" == "$name" ]] && { echo "$k"; return 0; }; done; k=$((k + 1)); done
  return 1
}

check_part() {
  local i j t

  # ============ General (any stack) ============

  # --- rm -r / -rf / -fr / -r -f / --recursive against broad/root-like paths ---
  if i=$(find_word rm); then
    local recursive=0 broad="" opts=1
    for (( j = i + 1; j < n; j++ )); do
      t="${w[j]}"; [[ "$t" == "|" ]] && break
      if (( opts )); then
        case "$t" in
          --) opts=0; continue ;;
          --no-preserve-root) deny "Blocked: rm --no-preserve-root is irreversible." ;;
          --recursive) recursive=1; continue ;;
          --*) continue ;;
          -?*) [[ "$t" == *[rR]* ]] && recursive=1; continue ;;
        esac
      fi
      grep -qE "$BROAD_RE" <<< "$t" && broad="$t"
    done
    (( recursive )) && [[ -n "$broad" ]] \
      && deny "Blocked: rm -r against '$broad' (a root-like or broad path) is irreversible."
  fi

  # --- git: find the subcommand after global options (git -C dir, -c k=v, --no-pager …) ---
  local gsub="" gi=""
  if i=$(find_word git); then
    for (( j = i + 1; j < n; j++ )); do
      case "${w[j]}" in
        -C|-c|--git-dir|--work-tree|--namespace|--exec-path|--config-env) j=$((j + 1)) ;;
        -*) ;;
        *) gsub="${w[j]}"; gi=$j; break ;;
      esac
    done
  fi

  if [[ "$gsub" == push ]]; then
    # --force / -f / -uf / --mirror / a +refspec overwrite history. --force-with-lease alone
    # is meaningfully safer and allowed; with a plain --force next to it, --force wins.
    local force=0 positional=0 to_protected=0
    for (( j = gi + 1; j < n; j++ )); do
      t="${w[j]}"; [[ "$t" == "|" ]] && break
      case "$t" in
        --force|--mirror) force=1 ;;
        --*) ;;
        -o) j=$((j + 1)) ;;
        -*) [[ "$t" == *f* ]] && force=1 ;;
        *) positional=$((positional + 1))
           [[ "$t" == +* ]] && force=1
           # refspecs after the remote: main, +main, HEAD:main, :main, refs/heads/main
           (( positional > 1 )) && grep -qE '^\+?([^:]*:)?(refs/heads/)?(main|master)$' <<< "$t" && to_protected=1 ;;
      esac
    done
    (( force )) && deny "Blocked: a force push (--force, -f, --mirror or a +refspec) can overwrite shared history. Use --force-with-lease if the intent is safe."
    (( to_protected )) && deny "Blocked: direct push to a protected branch (main/master). Use a feature branch and a PR."
  fi

  # --- git reset --hard ---
  if [[ "$gsub" == reset ]]; then
    for (( j = gi + 1; j < n; j++ )); do [[ "${w[j]}" == --hard ]] && deny "Blocked: 'git reset --hard' discards uncommitted work irreversibly."; done
  fi

  # --- direct commit/push while on a protected branch ---
  if [[ "$gsub" == commit || "$gsub" == push ]] && [[ "$current_branch" == "main" || "$current_branch" == "master" ]]; then
    deny "Blocked: direct commit/push to a protected branch ($current_branch). Use a feature branch and a PR."
  fi

  # ============ Java: Maven / Gradle ============

  has '\bgradle(w)?\b.*\bwrapper\b.*--gradle-version\b' \
    && deny "Blocked: 'gradle wrapper --gradle-version' rewrites the wrapper version for the whole team."
  if has '\bgradlew\b.*\bclean\b' && has '(build-cache|--no-build-cache|cleanBuildCache)'; then
    deny "Blocked: './gradlew clean' combined with build-cache flags can wipe a shared build cache, not just local output."
  fi
  # mvn, ./mvnw, mvnw.cmd: a deploy / release:perform goal (not a module or profile named like one)
  if i=$(find_word mvn mvnw mvn.cmd mvnw.cmd); then
    for (( j = i + 1; j < n; j++ )); do
      t="${w[j]}"; [[ "$t" == "|" ]] && break
      case "$t" in
        -pl|--projects|-P|--activate-profiles|-f|--file|-s|--settings|-gs|-T|--threads|-rf|--resume-from|-l|--log-file|-b|--builder|-t|--toolchains) j=$((j + 1)) ;;
        -*) ;;
        deploy|*:deploy|*:deploy-file|deploy:*|release:perform)
          deny "Blocked: 'mvn deploy'/'mvn release:perform' can publish artifacts to a real remote repo or cut an actual release." ;;
      esac
    done
  fi
  # gradle / ./gradlew: publish, :lib:publish, publishAllPublicationsTo…, publishToSonatype —
  # but not publishToMavenLocal, which only writes ~/.m2.
  if i=$(find_word gradle gradlew gradlew.bat); then
    for (( j = i + 1; j < n; j++ )); do
      t="${w[j]}"; [[ "$t" == "|" ]] && break
      case "$t" in
        -x|--exclude-task|-p|--project-dir|-b|--build-file|-c|--settings-file|-I|--init-script) j=$((j + 1)) ;;
        -*|*ToMavenLocal) ;;
        publish*|*:publish*)
          deny "Blocked: a Gradle publish task can push artifacts to a real remote repository (publishToMavenLocal is fine)." ;;
      esac
    done
  fi

  # ============ JS / React Native / Node / AWS ============

  # --- Package registry: publishing is always "production" ---
  # npm/pnpm/yarn/bun … publish (also pnpm -r publish, pnpm --filter x publish, yarn npm
  # publish), changeset publish, lerna publish — unless this part is a --dry-run.
  if i=$(find_word npm pnpm yarn bun changeset lerna) && ! has '--dry-run\b'; then
    for (( j = i + 1; j < n; j++ )); do
      t="${w[j]}"; [[ "$t" == "|" ]] && break
      case "$t" in
        --filter|-F|--workspace|-w|-C|--dir|--prefix|--tag|--access|--otp|--registry) j=$((j + 1)) ;;
        publish) deny "Blocked: publishing to the npm registry is public and effectively irreversible (use --dry-run to check a package)." ;;
      esac
    done
  fi

  # --- App stores: submissions reach real users' devices ---
  if has '\beas(-cli)?[[:space:]]+submit\b|\beas(-cli)?[[:space:]]+build\b.*--auto-submit|\bfastlane\b.*\b(deliver|supply|upload_to_app_store|upload_to_play_store)\b'; then
    deny "Blocked: this submits a build to the App Store / Play Store."
  fi
  if has '\bfastlane\b.*\b(pilot|upload_to_testflight)\b'; then
    allow_risky "TestFlight upload (reaches testers, not the public store)"
  fi

  # --- EAS Update: an OTA update reaches installed apps within minutes, no review ---
  if has '\beas(-cli)?[[:space:]]+update\b'; then
    local target
    target=$(grep -oiE -- '--(branch|channel)[= ]+[^[:space:]]+' <<< "$seg" | sed -E 's/^--(branch|channel)[= ]+//' | tr '\n' ' ')
    # --auto publishes to a branch named after the current git branch.
    if [[ -z "$target" ]] && has '--auto\b'; then
      target="$current_branch"
      [[ "$current_branch" == "main" || "$current_branch" == "master" ]] && target="$current_branch (production)"
    fi
    is_prod "$target" && deny "Blocked: 'eas update' to '${target% }' pushes JavaScript to production users' devices within minutes, with no store review."
    allow_risky "eas update to '${target:-default branch}' (non-production OTA update)"
  fi

  # --- Redis: FLUSHALL / FLUSHDB (wipes cached state and job queues) ---
  if has '\bredis-cli\b' && has '\bflush(all|db)\b'; then
    local host="" uri=""
    for (( j = 0; j < n; j++ )); do
      case "${w[j]}" in
        -h|--host) host="${w[j+1]:-}" ;;  --host=*) host="${w[j]#*=}" ;;  -h?*) host="${w[j]#-h}" ;;
        -u|--uri)  uri="${w[j+1]:-}" ;;   --uri=*)  uri="${w[j]#*=}" ;;
      esac
    done
    [[ -z "$host" && -n "$uri" ]] && host=$(url_host "$uri")
    [[ -z "$host" && -n "$uri" ]] && host="$uri"          # unreadable URI: judge the raw string
    by_target "$host" "redis FLUSHALL/FLUSHDB (wipes all cached state and job queues)"
  fi

  # --- Postgres: DROP / TRUNCATE via psql, dropdb ---
  if { has '\bpsql\b' && has '\b(drop[[:space:]]+(table|database|schema)|truncate)\b'; } || has '\bdropdb\b'; then
    local host="" url=""
    for (( j = 0; j < n; j++ )); do
      case "${w[j]}" in
        -h|--host) host="${w[j+1]:-}" ;;  --host=*) host="${w[j]#*=}" ;;  -h?*) host="${w[j]#-h}" ;;
        PGHOST=*|host=*) host="${w[j]#*=}" ;;
      esac
    done
    [[ -z "$host" && -n "${PGHOST:-}" ]] && host="$PGHOST"
    url=$(grep -oE 'postgres(ql)?://[^[:space:]]+' <<< "$seg" | head -n1)
    if [[ -n "$host" ]]; then
      by_target "$host" "destructive SQL (DROP/TRUNCATE)"
    elif [[ -n "$url" ]]; then
      judge_url "$url" "destructive SQL (DROP/TRUNCATE)"
    elif has '\$\{?DATABASE_URL'; then
      local u urls; urls=$(database_urls)
      while IFS= read -r u; do [[ -n "$u" ]] && judge_url "$u" "destructive SQL (DROP/TRUNCATE) via \$DATABASE_URL"; done <<< "$urls"
      [[ -z "$urls" ]] && allow_risky "destructive SQL via \$DATABASE_URL (couldn't resolve it)"
    elif has '(\bpsql|\bdropdb)\b.*\$\{?[A-Za-z_]'; then
      # connection string in some other variable ($PROD_URL, "$DB"): can't resolve it, so judge the name
      is_prod "$seg" && deny "Blocked: destructive SQL through a connection variable that looks like production."
      allow_risky "destructive SQL through a connection variable the guard couldn't resolve"
    fi
  fi

  # --- ORM resets: the target is whatever DATABASE_URL points at ---
  if has '\bprisma[[:space:]]+migrate[[:space:]]+reset\b|\bprisma[[:space:]]+db[[:space:]]+push\b.*--force-reset\b|\bdrizzle-kit[[:space:]]+(push|drop)\b'; then
    local u urls; urls=$(database_urls)
    [[ -z "$urls" ]] && allow_risky "ORM reset/push with no DATABASE_URL found"
    while IFS= read -r u; do
      [[ -n "$u" ]] && judge_url "$u" "ORM reset/push (drops and recreates the schema)"
    done <<< "$urls"
  fi

  # --- AWS: deletes that remove data, content delivery, or running infrastructure ---
  # Global options may come first (aws --profile prod s3 rb …). Any delete-*/terminate-*/
  # remove-*/purge-*/deregister-* operation counts, plus the s3 high-level deletes.
  if find_word aws >/dev/null && { has '\bs3[[:space:]]+rm\b.*--recursive\b|\bs3[[:space:]]+sync\b.*--delete\b|\bs3[[:space:]]+rb\b' \
       || has '[[:space:]]((batch-)?delete|terminate|remove|purge|deregister)-[a-z0-9-]+\b|[[:space:]]schedule-key-deletion\b'; }; then
    local endpoint
    endpoint=$(grep -oE -- '--endpoint-url[= ]+[^[:space:]]+' <<< "$seg" | head -n1 | sed -E 's/^--endpoint-url[= ]+//')
    if [[ -n "$endpoint" ]] && is_local "$(url_host "$endpoint")"; then
      :   # LocalStack — local dev
    elif is_prod "$seg" || is_prod "$norm" || is_prod "${AWS_PROFILE:-}"; then
      deny "Blocked: destructive AWS command aimed at production (bucket/profile/identifier matches the prod pattern)."
    else
      allow_risky "destructive AWS command against a non-production target"
    fi
  fi

  # --- Infrastructure as code: destroy / unattended apply ---
  if has '\bterraform\b.*\b(destroy|apply\b.*(-auto-approve|-destroy))' || has '\bcdk[[:space:]]+destroy\b|\bsam[[:space:]]+delete\b|\b(serverless|sls)[[:space:]]+remove\b'; then
    local chdir ws_file tf_ws
    chdir=$(grep -oE -- '-chdir=[^[:space:]]+' <<< "$seg" | head -n1 | cut -d= -f2-)
    ws_file="${cwd:-.}/${chdir:+$chdir/}.terraform/environment"
    tf_ws=$([[ -f "$ws_file" ]] && cat "$ws_file" || true)
    # the whole command counts here, so 'cd envs/prod && terraform destroy' is caught
    if is_prod "$norm" || is_prod "$cwd" || is_prod "$tf_ws" || is_prod "${AWS_PROFILE:-}"; then
      deny "Blocked: infrastructure destroy/unattended apply aimed at production (${tf_ws:+workspace '$tf_ws', }command or directory matches the prod pattern)."
    fi
    allow_risky "infrastructure destroy / unattended apply against a non-production workspace/stack"
  fi
}

while IFS= read -r seg; do
  [[ -z "${seg//[[:space:]]/}" ]] && continue
  read -ra w <<< "$seg"; n=${#w[@]}
  check_part
done <<< "$norm"

# Nothing denied: let it run. Destructive-but-non-production commands are logged.
[[ -n "$risky" ]] && journal destructive-guard allowed-risky "$risky — command: $(redact "$command")"
exit 0
