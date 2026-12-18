#!/usr/bin/env bash
# Prints /cr re-review step 5's evidence for each request: the ask, the author's
# reply, the request-check sub-agent's check, the findings naming the request
# id, and the code at the checked line, so the model checks every request
# from one listing instead of querying the ledger and reading whole files.
# jq programs below use $ variables of their own, not shell ones.
# shellcheck disable=SC2016
set -euo pipefail

usage() { echo "usage: ${0##*/} <pr-number> [--context <lines>]" >&2; exit 2; }
die() { echo "rereview-check: $1" >&2; exit 1; }
[[ $# -ge 1 && $1 =~ ^[1-9][0-9]*$ ]] || usage
n=$1; shift
context=5
if [[ $# -gt 0 ]]; then
  [[ $# -eq 2 && $1 == --context && $2 =~ ^[0-9]+$ ]] || usage
  context=$2
fi

requests=tmp/rereview-$n-requests.json
check=tmp/rereview-$n-requests-check.json
[[ -s $requests ]] || die "missing $requests; run step 2 first"
findings=$(mktemp) empty=$(mktemp) anchored=$(mktemp)
trap 'rm -f "$findings" "$empty" "$anchored"' EXIT
echo '[]' >"$empty"

# Same files, order and prefixes as triple-review-merge.sh, so ids match its listing.
for entry in gemini-review:g code-review:c ponytail-review:p; do
  path=tmp/triple-review-$n-${entry%%:*}.json
  [[ -f $path ]] || continue
  jq -e 'type == "array"' "$path" >/dev/null 2>&1 || die "$path is not a JSON array; rerun triple-review-merge.sh $n"
  jq -c --arg p "${entry##*:}" 'to_entries[] | .value + {id: "\($p)\(.key + 1)"}' "$path" >>"$findings"
done
if [[ -f $check ]]; then
  jq -e 'type == "array" and all(.[]; type == "object")' "$check" >/dev/null 2>&1 ||
    die "$check is not a JSON array of objects; SendMessage the request-check sub-agent to rewrite it"
else
  echo "check: missing $check"
  check=$empty
fi
# Each check's quote is the code it rests on: anchoring moves a stale line to
# that code and tags a quote found nowhere, which marks invented evidence.
jq -c '.[]' "$check" | perl "${BASH_SOURCE[0]%/*}/../triple-review/anchor-quotes.pl" | jq -s . >"$anchored"
check=$anchored

jq -rn --slurpfile req "$requests" --slurpfile chk "$check" --slurpfile found "$findings" '
  def flat: tostring | gsub("\\s+"; " ");
  def ln: if (tostring | test("^[1-9][0-9]*$")) then tostring | tonumber else null end;
  def ids: if . == [] then "none" else map(flat) | join(",") end;
  $req[0] as $requests | $chk[0] as $checks
  # Each path prints once in this legend; rows cite its id (F1), since full
  # paths repeated three times a request were a fifth of the output.
  | ([$requests[].file, $checks[].file] | map(select(type == "string")) | unique) as $files
  | def fid: . as $f | "F\(($files | map(. == $f) | index(true)) + 1)";
    def at: if type == "string" then fid else "?" end;
    "requests: \($requests | length), checks: \($checks | length)",
    "requests with no check: \([$requests[].id] - [$checks[].id] | ids)",
    "checks with no request: \([$checks[].id] - [$requests[].id] | ids)",
    "files:",
    ($files | to_entries[] | "  F\(.key + 1) \(.value)"),
    ($requests[] as $q
      | [$checks[] | select(.id == $q.id)] as $qc
      | "",
        "== \($q.id) \($q.kind) by \($q.by // "?")\(if $q.thread_resolved then ", thread resolved" else "" end) ==",
        "ask: \($q.ask | flat)",
        "reply: \($q.author_reply // "none" | flat)",
        "reviewed at: \(if $q.file then "\($q.file | at):\($q.line // "?")" else "no location" end)",
        (if $qc == [] then "check: none"
         else $qc[] | "check: \(.status // "?") at \(.file | at):\(.line // "?")\(if .anchor then " [\(.anchor)]" else "" end) | \(.note // "" | flat)" end),
        ($found[] | select(.claim | tostring | test("\\b\($q.id)\\b"))
          | "  \(.id) [\(.severity // "?")] \(.claim | flat) | fix: \(.fix // "none" | flat)"
            + (if .dropped then " | dropped: \(.dropped | flat)" else "" end)),
        # The checked line is current; the review-time line may have moved since.
        # A done check whose quote anchored at its line prints the quote alone:
        # the check already read the code, and these windows were a quarter of
        # the output in one run. span 0 prints the full window.
        ([($qc[] | select(.file != null and (.line | ln) != null)
            | {file, line: (.line | ln), at: "checked line",
               span: (if .status == "done" and .anchor == null and (.quote | type) == "string"
                      then .quote | rtrimstr("\n") | split("\n") | length else 0 end)}),
          ($q | select(.file != null and (.line | ln) != null)
            | {file, line: (.line | ln), at: "review-time line, may have moved", span: 0})]
          | first // empty
          | "@@\t\(.file)\t\(.file | fid)\t\(.line)\t\(.at)\t\($q.id)\t\(.span)"))
' | {
# file:line -> the request whose window printed it, so overlapping windows
# print each line once.
declare -A shown
while IFS= read -r row; do
  if [[ $row != @@* ]]; then
    printf '%s\n' "$row"
    continue
  fi
  IFS=$'\t' read -r _ file fid line at rid span <<<"$row"
  if [[ ! -f $file ]]; then
    printf -- '-- %s:%s not in the working tree --\n' "$fid" "$line"
    continue
  fi
  if ((span)); then
    first=$line last=$((line + span - 1)) at="quoted lines at $at"
  else
    first=$((line > context ? line - context : 1)) last=$((line + context))
  fi
  # Lines an earlier window printed are skipped; the cited line always prints.
  skip=() owners=()
  for ((l = first; l <= last; l++)); do
    owner=${shown["$file:$l"]:-}
    if [[ -z $owner ]]; then
      shown["$file:$l"]=$rid
    elif ((l != line)); then
      skip+=("$l")
      [[ " ${owners[*]} " == *" $owner "* ]] || owners+=("$owner")
    fi
  done
  note=
  ((${#owners[@]})) && note=", lines shown under $(IFS=,; echo "${owners[*]}") omitted"
  printf -- '-- %s:%s (%s%s) --\n' "$fid" "$line" "$at" "$note"
  # ">" marks the cited line.
  CITED=$line FIRST=$first LAST=$last SKIP=$(IFS=,; echo "${skip[*]}") perl -ne '
    BEGIN { %skip = map { $_ => 1 } split /,/, $ENV{SKIP} }
    printf("%6d%s %s", $., ($. == $ENV{CITED} ? ">" : " "), $_) if $. >= $ENV{FIRST} && !$skip{$.};
    exit if $. >= $ENV{LAST}' -- "$file"
done
}
