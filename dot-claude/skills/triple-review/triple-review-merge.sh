#!/usr/bin/env bash
# Merges the three reviewers' findings for /triple-review step 3: checks each
# file, counts it, groups findings by file:line and prints each group with the
# code around the cited line, so the orchestrator verifies from one compact
# listing instead of reading three JSON files and whole source files.
# jq programs below use $ variables of their own, not shell ones.
# shellcheck disable=SC2016
set -euo pipefail

usage() { echo "usage: ${0##*/} <pr-number> [--context <lines>]" >&2; exit 2; }
[[ $# -ge 1 && $1 =~ ^[1-9][0-9]*$ ]] || usage
n=$1; shift
context=5
if [[ $# -gt 0 ]]; then
  [[ $# -eq 2 && $1 == --context && $2 =~ ^[0-9]+$ ]] || usage
  context=$2
fi

# Prefix letters give every finding an id (g3, c1, p2) to map to a number.
reviewers=(gemini-review:g code-review:c ponytail-review:p)
records=$(mktemp)
trap 'rm -f "$records"' EXIT
invalid=0 total=0
for entry in "${reviewers[@]}"; do
  name=${entry%%:*} prefix=${entry##*:}
  path=tmp/triple-review-$n-$name.json
  if [[ ! -f $path ]]; then
    echo "$name: missing $path"
    continue
  fi
  if ! err=$(jq -e 'type == "array"' "$path" 2>&1 >/dev/null); then
    echo "$name: invalid $path: ${err:-not a JSON array}"
    invalid=1
    continue
  fi
  count=$(jq length "$path")
  total=$((total + count))
  echo "$name: $count"
  jq -c --arg p "$prefix" 'to_entries[] | .value + {id: "\($p)\(.key + 1)"}' "$path" >>"$records"
done
echo "total: $total"
# A bad file needs its sub-agent to rewrite it before any verification.
((invalid == 0)) || exit 1

# Groups sort by file then line; findings with no file come last.
jq -rs '
  def flat: tostring | gsub("\\s+"; " ");
  group_by([(.file == null), .file, .line])
  | .[]
  | "@@\t\(.[0].file // "")\t\(.[0].line // "")",
    (.[] | "  \(.id) [\(.severity // "?")] \(.claim | flat) | fix: \(.fix // "none" | flat)"
           + (if .dropped then " | dropped: \(.dropped | flat)" else "" end))
' "$records" | while IFS= read -r row; do
  if [[ $row != @@* ]]; then
    printf '%s\n' "$row"
    continue
  fi
  IFS=$'\t' read -r _ file line <<<"$row"
  if [[ -z $file ]]; then
    printf '\n== no location: search the code for each claim ==\n'
  elif [[ ! -f $file ]]; then
    printf '\n== %s:%s (not in the working tree) ==\n' "$file" "$line"
  elif [[ ! $line =~ ^[0-9]+$ ]]; then
    printf '\n== %s (no line: search the file) ==\n' "$file"
  else
    printf '\n== %s:%s ==\n' "$file" "$line"
    first=$((line > context ? line - context : 1))
    last=$((line + context))
    # ">" marks the cited line.
    CITED=$line FIRST=$first LAST=$last perl -ne 'printf("%6d%s %s", $., ($. == $ENV{CITED} ? ">" : " "), $_) if $. >= $ENV{FIRST}; exit if $. >= $ENV{LAST}' -- "$file"
  fi
done
