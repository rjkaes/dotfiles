#!/usr/bin/env bash
# Merges the three reviewers' findings for /triple-review step 3: checks each
# file, counts it, groups findings by file and prints them under the code
# around their cited lines, so the orchestrator verifies from one compact
# listing instead of reading three JSON files and whole source files.
# anchor-quotes.pl first moves each line to where its quoted code is.
# jq programs below use $ variables of their own, not shell ones.
# shellcheck disable=SC2016
set -euo pipefail

usage() { echo "usage: ${0##*/} <pr-number> [--context <lines>] [--fixes <fixes.md>] [--architecture]" >&2; exit 2; }
[[ $# -ge 1 && $1 =~ ^[1-9][0-9]*$ ]] || usage
n=$1; shift
context=5 fixes='' architecture=0
while [[ $# -gt 0 ]]; do
  case $1 in
    --context) [[ $# -ge 2 && $2 =~ ^[0-9]+$ ]] || usage; context=$2; shift 2 ;;
    --fixes) [[ $# -ge 2 ]] || usage; fixes=$2; shift 2 ;;
    --architecture) architecture=1; shift ;;
    *) usage ;;
  esac
done
[[ -z $fixes || -s $fixes ]] || { echo "triple-review-merge: missing $fixes" >&2; exit 1; }

# Prefix letters give every finding an id (g3, c1, p2) to map to a number.
reviewers=(gemini-review:g code-review:c ponytail-review:p)
# /cr's fourth reviewer; opt-in, so a stale file never joins a plain run.
((architecture)) && reviewers+=(architecture:a)
records=$(mktemp) raw=$(mktemp) tags=$(mktemp)
trap 'rm -f "$records" "$raw" "$tags"' EXIT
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
  jq -c --arg p "$prefix" 'to_entries[] | .value + {id: "\($p)\(.key + 1)"}' "$path" >>"$raw"
done
echo "total: $total"
# A bad file needs its sub-agent to rewrite it before any verification.
((invalid == 0)) || exit 1
perl "${BASH_SOURCE[0]%/*}/anchor-quotes.pl" <"$raw" >"$records"

# Only a positive integer line gets a window; any other value is shown as given.
normalize='def ln: if (.line | tostring | test("^[1-9][0-9]*$")) then .line | tostring | tonumber else null end;'

# --fixes: git blame each cited line and tag it by whether a fix commit wrote it.
echo '{}' >"$tags"
if [[ -n $fixes ]]; then
  declare -A is_fix=()
  while read -r sha; do
    is_fix[$(git rev-parse --verify "$sha^{commit}")]=1
  done < <(perl -ne '$s = 1 if /^## Fix commits/; $s = 0 if /^## Files/; print "$1\n" if $s && /^([0-9a-f]{4,}) /' "$fixes")
  while IFS=$'\t' read -r file line; do
    sha=$(git blame --porcelain -L "$line,$line" -- "$file" 2>/dev/null | perl -ne 'print((split)[0]); exit' || true)
    if [[ -z $sha ]]; then tag='no blame'
    elif [[ $sha =~ ^0+$ ]]; then tag=uncommitted
    elif [[ -n ${is_fix[$sha]:-} ]]; then tag='fix range'
    else tag=pre-existing
    fi
    jq -cn --arg k "$file:$line" --arg t "$tag" '{key: $k, value: $t}'
  done < <(jq -rs "$normalize"'[.[] | select(.file != null) | {file, l: ln} | select(.l != null)] | unique[] | "\(.file)\t\(.l)"' "$records") |
    jq -s from_entries >"$tags"
fi

# Files sort by name, no-file findings last. Cited lines whose windows overlap
# or touch share one window, so no code line prints twice.
jq -rs --argjson ctx "$context" --slurpfile tags "$tags" "$normalize"'
  def flat: tostring | gsub("\\s+"; " ");
  def row: "  \(.id)"
    + (if .line != null then " @\(.line | flat)" else "" end)
    + " [\(.severity // "?")]"
    + (if .anchor then " [\(.anchor)]" else "" end)
    + ($tags[0]["\(.file):\(.ln)"] as $t | if $t then " [\($t)]" else "" end)
    + " \(.claim | flat) | fix: \(.fix // "none" | flat)"
    + (if .dropped then " | dropped: \(.dropped | flat)" else "" end);
  map(. + {ln: ln})
  | group_by([(.file == null), .file])[]
  | if .[0].file == null then "@@\t\t", (.[] | row)
    else
      . as $group
      | ([.[].ln | select(. != null)] | unique
          | reduce .[] as $l ([]; if length > 0 and $l - .[-1][-1] <= 2 * $ctx + 1 then .[-1] += [$l] else . + [[$l]] end)) as $clusters
      | ($clusters[] as $c
          | "@@\t\($group[0].file)\t\($c | join(","))",
            ($group | map(select(.ln as $l | $c | any(. == $l))) | sort_by(.ln)[] | row)),
        ($group | map(select(.ln == null)) | if length > 0 then "@@\t\(.[0].file)\t", (.[] | row) else empty end)
    end
' "$records" | while IFS= read -r row; do
  if [[ $row != @@* ]]; then
    printf '%s\n' "$row"
    continue
  fi
  # Tab is IFS whitespace, so empty fields collapse: file and lines come out empty.
  IFS=$'\t' read -r _ file lines <<<"$row"
  if [[ -z $file ]]; then
    printf '\n== no location: search the code for each claim ==\n'
  elif [[ ! -f $file ]]; then
    printf '\n== %s%s (not in the working tree) ==\n' "$file" "${lines:+:$lines}"
  elif [[ -z $lines ]]; then
    printf '\n== %s (no line: search the file) ==\n' "$file"
  else
    printf '\n== %s:%s ==\n' "$file" "$lines"
    first=${lines%%,*} last=${lines##*,}
    first=$((first > context ? first - context : 1))
    last=$((last + context))
    # ">" marks each cited line.
    CITED=$lines FIRST=$first LAST=$last perl -ne 'BEGIN { %cited = map { $_ => 1 } split /,/, $ENV{CITED} } printf("%6d%s %s", $., ($cited{$.} ? ">" : " "), $_) if $. >= $ENV{FIRST}; exit if $. >= $ENV{LAST}' -- "$file"
  fi
done
