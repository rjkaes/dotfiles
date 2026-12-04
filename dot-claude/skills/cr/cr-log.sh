#!/usr/bin/env bash
# /cr's outcome log. "cr-log.sh <n>" appends tmp/cr-<n>-outcomes.jsonl, one
# line per finding the user triaged, to the log; "cr-log.sh --summary [days]"
# prints the counts /cr tune proposes rules from. Posted and missed findings
# are logged too: tuning on dismissals alone teaches the review to suppress
# real problems.
# jq programs below use $ variables of their own, not shell ones.
# shellcheck disable=SC2016
set -euo pipefail
# shellcheck source=SCRIPTDIR/../gemini-review/gh-quiet.sh
source "${BASH_SOURCE[0]%/*}/../gemini-review/gh-quiet.sh"

log=${CR_LOG:-$HOME/.claude/state/cr-outcomes.jsonl}
usage() { echo "usage: ${0##*/} <pr-number> | --summary [days]" >&2; exit 2; }
[[ $# -ge 1 ]] || usage

if [[ $1 == --summary ]]; then
  days=${2:-30}
  [[ $# -le 2 && $days =~ ^[1-9][0-9]*$ ]] || usage
  [[ -s $log ]] || { echo "no outcomes logged yet: $log"; exit 0; }
  jq -rs --argjson days "$days" '
    (now - $days * 86400 | strftime("%Y-%m-%d")) as $since
    | map(select(.date >= $since)) as $recent
    | "\($recent | length) findings in \($days) days (since \($since)), \($recent | map([.repo, .pr]) | unique | length) PRs",
      "",
      "by outcome:",
      ($recent | group_by(.outcome)[] | "  \(.[0].outcome): \(length)"),
      "",
      "by category and outcome, 3 or more (rule candidates):",
      ($recent | group_by([.category, .outcome])[] | select(length >= 3)
        | "  \(.[0].category) \(.[0].outcome): \(length); reasons: \(map(.reason // "none") | unique | join("; "))"),
      "",
      "missed (caught by the user, not the review):",
      ($recent | map(select(.outcome == "missed"))
        | if length == 0 then "  none" else .[] | "  \(.repo)#\(.pr) \(.category): \(.claim)" end)
  ' "$log"
  exit 0
fi

[[ $# -eq 1 && $1 =~ ^[1-9][0-9]*$ ]] || usage
n=$1
outcomes=tmp/cr-$n-outcomes.jsonl
[[ -s $outcomes ]] || { echo "cr-log: missing $outcomes" >&2; exit 1; }
repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)

# Errors name the line at fault so only that line gets rewritten.
entries=$(jq -cs --arg repo "$repo" --argjson pr "$n" --arg date "$(date -u +%F)" '
  to_entries[] | .key as $i | .value
  | if type != "object" then error("line \($i + 1): not an object")
    elif (.outcome | IN("posted", "optional", "dropped", "refuted", "missed") | not) then
      error("line \($i + 1): outcome must be posted, optional, dropped, refuted or missed")
    elif ((.category | type) != "string" or (.category | test("^[a-z0-9]+(-[a-z0-9]+)*$") | not)) then
      error("line \($i + 1): category must be a kebab-case slug")
    elif ((.claim | type) != "string" or .claim == "") then error("line \($i + 1): claim must be a non-empty string")
    elif (.outcome | IN("dropped", "optional")) and ((.reason | type) != "string" or .reason == "") then
      error("line \($i + 1): a dropped or optional finding needs its reason")
    else {date: $date, repo: $repo, pr: $pr, finding: (.finding // null), label: (.label // null),
          category, claim, outcome, reason: (.reason // null)} end
' "$outcomes")
mkdir -p "${log%/*}"
printf '%s\n' "$entries" >>"$log"
printf 'logged: %d findings to %s\n' "$(wc -l <<<"$entries" | tr -d ' ')" "$log"
