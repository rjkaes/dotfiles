#!/usr/bin/env bash
# Builds tmp/rereview-<n>-requests.json for /cr re-review step 2. The model
# writes only the judgment, one JSON line per request in
# tmp/rereview-<n>-asks.jsonl: {"src":"S3","kind":"change","ask":"...","reply":"..."}.
# Every other field is copied here from the skeleton, so the model never
# writes the ledger out in full.
# jq programs below use $ variables of their own, not shell ones.
# shellcheck disable=SC2016
set -euo pipefail

[[ $# -eq 1 && $1 =~ ^[1-9][0-9]*$ ]] || { echo "usage: ${0##*/} <pr-number>" >&2; exit 2; }
n=$1
skeleton=tmp/rereview-$n-skeleton.json
asks=tmp/rereview-$n-asks.jsonl
requests=tmp/rereview-$n-requests.json
[[ -s $skeleton ]] || { echo "rereview-ledger: missing $skeleton; run rereview-skeleton.sh $n first" >&2; exit 1; }
[[ -f $asks ]] || { echo "rereview-ledger: missing $asks" >&2; exit 1; }

# Errors name the asks line at fault so the model fixes one line, not all.
jq -n --slurpfile sk "$skeleton" --slurpfile asks "$asks" '
  ($sk[0] | [
      (.threads[] | {src, by, role: "reviewer", url, file, line, reviewed_at, thread_resolved}),
      (.reviews[] | {src, by, role: "reviewer", url, file: null, line: null, reviewed_at, thread_resolved: null}),
      (.conversation[] | {src, by, role, url, file: null, line: null, reviewed_at: null, thread_resolved: null})
    ] | map({key: .src, value: .}) | from_entries) as $sources
  | [$asks | to_entries[] | .key as $i | .value
      | if type != "object" then error("asks line \($i + 1): not an object")
        elif ($sources[.src?] == null) then error("asks line \($i + 1): unknown src \(.src)")
        elif ($sources[.src].role != "reviewer") then
          error("asks line \($i + 1): src \(.src) is a \($sources[.src].role) comment; requests come from reviewers")
        elif (.kind | IN("change", "question") | not) then error("asks line \($i + 1): kind must be change or question")
        elif ((.ask | type) != "string" or .ask == "") then error("asks line \($i + 1): ask must be a non-empty string")
        elif ((.reply | type) | IN("string", "null") | not) then error("asks line \($i + 1): reply must be a string or null")
        else . end]
  # Stable sort: ids follow skeleton order whatever order the lines came in.
  | sort_by(.src | ltrimstr("S") | tonumber)
  | to_entries
  | map(.value as $a | $sources[$a.src] as $s | {
      id: "R\(.key + 1)", by: $s.by, url: $s.url, file: $s.file, line: $s.line,
      kind: $a.kind, ask: $a.ask, reviewed_at: $s.reviewed_at,
      author_reply: $a.reply, thread_resolved: $s.thread_resolved, src: $a.src})
' >"$requests.tmp"
mv "$requests.tmp" "$requests"

# The review legs read this and name a request's id when they report it
# again; it carries only the ask and the reply, not the threads.
settled=tmp/rereview-$n-settled.md
jq -r '
  def flat: tostring | gsub("\\s+"; " ");
  "# Requests from earlier review rounds", "",
  (.[] | "- \(.id) \(.kind)\(if .file then ", \(.file):\(.line // "?")" else "" end): \(.ask | flat) | reply: \(.author_reply // "none" | flat)")
' "$requests" >"$settled"

# Findings the reviewer dropped or refuted in /cr: a leg that finds one again
# names its cr- id, and the report shows the earlier decision.
outcomes=tmp/cr-$n-outcomes.jsonl
carried=0
if [[ -s $outcomes ]]; then
  carried=$(jq -s '[.[] | select(.outcome | IN("dropped", "refuted"))] | length' "$outcomes")
  jq -rs '
    def flat: tostring | gsub("\\s+"; " ");
    [.[] | select(.outcome | IN("dropped", "refuted"))] | select(length > 0)
    | "", "# Findings dropped in /cr", "",
      (.[] | "- cr-\(.finding // "?") \(.outcome): \(.claim | flat) | reason: \(.reason // "none" | flat)")
  ' "$outcomes" >>"$settled"
fi

jq -r --slurpfile sk "$skeleton" --arg path "$requests" '
  # Author and steward comments never hold requests, so only reviewer sources count.
  ([$sk[0] | (.threads, .reviews)[], (.conversation[] | select(.role == "reviewer")) | .src] - [.[].src]) as $skipped
  | "\($path): \(length) requests (\(map(select(.kind == "change")) | length) change, \(map(select(.kind == "question")) | length) question)",
    "sources with no request: \(if $skipped == [] then "none" else $skipped | join(",") end)"
' "$requests"
echo "settled: $settled"
echo "cr findings carried: $carried"
