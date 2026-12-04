#!/usr/bin/env bash
# Saves PR #<n>'s title and body to tmp/triple-review-<n>-pr.md, so reviewer
# prompts point at the file and the orchestrator never pastes the body, and
# reports whether HEAD is the PR head. Run from the repo root.
set -euo pipefail
# shellcheck source=SCRIPTDIR/../gemini-review/gh-quiet.sh
source "${BASH_SOURCE[0]%/*}/../gemini-review/gh-quiet.sh"

[[ $# -eq 1 && $1 =~ ^[1-9][0-9]*$ ]] || { echo "usage: ${0##*/} <pr-number>" >&2; exit 2; }
n=$1
mkdir -p tmp
pr=tmp/triple-review-$n-pr.md

meta=$(gh pr view "$n" --json title,body,baseRefName,headRefOid)
# HTML comments are PR-template boilerplate, never the author's intent.
jq -r '"# \(.title)\n\n\(.body // "" | gsub("<!--[\\s\\S]*?-->"; ""))"' <<<"$meta" >"$pr"
pr_head=$(jq -r .headRefOid <<<"$meta")
local_head=$(git rev-parse HEAD)

printf 'pr: %s (%s bytes)\n' "$pr" "$(wc -c <"$pr" | tr -d ' ')"
jq -r '"title: \(.title)", "base: \(.baseRefName)"' <<<"$meta"
if [[ $local_head == "$pr_head" ]]; then
  echo 'head: match'
else
  echo "head: differs (HEAD $local_head, PR $pr_head)"
fi
