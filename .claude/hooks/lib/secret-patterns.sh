#!/usr/bin/env bash
# Shared secret/PII regex patterns for Secret & PII Exposure Guard Hook.
# Each entry is "label|regex" — split on the FIRST "|" only, so a regex
# containing its own "|" alternations (most of these do) still parses
# correctly as long as the label itself never contains one.
# Portable ERE only (BSD grep on macOS): no \b, \d, \s; word edges are
# written as bracket classes like (^|[^A-Za-z0-9]).

# Matched case-SENSITIVELY: these prefixes are case-exact, and matching them
# case-insensitively only adds false positives.
SECRET_PATTERNS=(
  "AWS Access Key ID|(^|[^A-Za-z0-9])(AKIA|ASIA)[0-9A-Z]{16}([^A-Za-z0-9]|$)"
  "GitHub Token|gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{50,}"
  "Google API Key|AIza[0-9A-Za-z_-]{35}"
  "Slack Token|xox[baprs]-[A-Za-z0-9-]{10,}"
  "Stripe Live Key|(sk|rk)_live_[0-9a-zA-Z]{24,}"
  "OpenAI/Anthropic-style API Key|(^|[^A-Za-z0-9_-])sk-(ant-[a-z0-9]+-|proj-|svcacct-|admin-)?[A-Za-z0-9_-]{20,}"
  "Private Key Block|-----BEGIN ([A-Z0-9]+ )*PRIVATE KEY( BLOCK)?-----"
  "Alpaca API Key ID (paper or live)|(^|[^A-Za-z0-9])(PK|AK)[0-9A-Z]{18}([^A-Za-z0-9]|$)"
  "JWT|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"
)

# Matched case-insensitively, and only counted when the matched text isn't
# an obvious non-secret (NOT_A_SECRET_RE): a placeholder, a reference to an
# env var / config property, or a code expression like req.body.password.
SECRET_PATTERNS_CI=(
  "AWS Secret Access Key (heuristic)|aws_secret_access_key[[:space:]]*[:=][[:space:]]*[\"']?[A-Za-z0-9/+=]{40}"
  "Generic hardcoded secret (quoted literal)|(secret|password|passwd|api_?key|access_?token|auth_?token|private_?key)[A-Za-z0-9_]*[\"']?[[:space:]]*[:=][[:space:]]*[\"'][^\"'[:space:]\$]{12,}[\"']"
  "Generic hardcoded secret (config line)|^[[:space:]]*(export[[:space:]]+)?[A-Za-z0-9_.-]*(secret|password|passwd|api_?key|access_?token|auth_?token|private_?key)[A-Za-z0-9_.-]*[[:space:]]*[:=][[:space:]]*[^\"'[:space:]\$<{(%][^[:space:]()]{11,}[[:space:]]*$"
)
NOT_A_SECRET_RE='your|example|changeme|change_me|placeholder|replace|dummy|sample|xxxx|redacted|<|\*\*\*|process\.env|os\.environ|getenv|[:=][[:space:]]*["'\'']?[A-Za-z_$][A-Za-z0-9_$]*(\.[A-Za-z_$][A-Za-z0-9_$]*)+["'\'']?[[:space:]]*[;,]?$|[:=][[:space:]]*["'\'']?[A-Za-z_]+["'\'']?[[:space:]]*[;,]?$'

# Luhn check, so a random 16-digit id or timestamp isn't read as a card number.
luhn() {
  local s="$1" sum=0 i d alt=0
  [[ -z "${s//${s:0:1}/}" ]] && return 1          # 0000…, 1111… aren't cards
  for (( i = ${#s} - 1; i >= 0; i-- )); do
    d=${s:i:1}
    if (( alt )); then d=$(( d * 2 )); (( d > 9 )) && d=$(( d - 9 )); fi
    sum=$(( sum + d )); alt=$(( 1 - alt ))
  done
  (( sum % 10 == 0 ))
}

# Prints matched labels, one per line — never the matched text itself, so
# a denial reason (which Claude sees) can't re-leak the secret it's
# denying.
scan_for_secrets() {
  local text="$1" entry label regex c
  for entry in "${SECRET_PATTERNS[@]}"; do
    label="${entry%%|*}"; regex="${entry#*|}"
    printf '%s\n' "$text" | grep -qE -e "$regex" && echo "$label"
  done
  for entry in "${SECRET_PATTERNS_CI[@]}"; do
    label="${entry%%|*}"; regex="${entry#*|}"
    [[ -n "$(printf '%s\n' "$text" | grep -oiE -e "$regex" | grep -viE -e "$NOT_A_SECRET_RE")" ]] && echo "$label"
  done
  # SSN-shaped: 3-2-4 digits not inside a longer number or dash-separated id.
  printf '%s\n' "$text" | grep -qE '(^|[^0-9-])[0-9]{3}-[0-9]{2}-[0-9]{4}([^0-9-]|$)' \
    && echo "US Social Security Number (heuristic)"
  # Card-shaped: a standalone 15–16 digit run (optionally grouped in 4s) that passes Luhn.
  while IFS= read -r c; do
    [[ -n "$c" ]] && luhn "$c" && { echo "Credit Card Number (Luhn-valid)"; break; }
  done < <(printf '%s\n' "$text" | grep -oE '(^|[^0-9])[0-9]{4}([- ]?[0-9]{4}){2}[- ]?[0-9]{3,4}([^0-9]|$)' | tr -cd '0-9\n')
}
