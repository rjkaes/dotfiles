#!/usr/bin/env bash
# Maps /cr re-review step 3's fix range: the commits added or changed since each
# review, by git range-diff against the reviewed commit. Writes the
# range-diff to tmp/rereview-<n>-rangediff.txt and the range to
# tmp/rereview-<n>-fixes.md; prints only a summary, so neither file has to
# enter the model's context.
set -euo pipefail

usage() { echo "usage: ${0##*/} <pr-number> [--from <commit>]" >&2; exit 2; }
die() { echo "rereview-fixes: $1" >&2; exit "${2:-1}"; }

[[ $# -ge 1 && $1 =~ ^[1-9][0-9]*$ ]] || usage
n=$1; shift
from_override=''
if [[ $# -gt 0 ]]; then
  [[ $# -eq 2 && $1 == --from ]] || usage
  from_override=$2
fi

skeleton=tmp/rereview-$n-skeleton.json
requests=tmp/rereview-$n-requests.json
rangediff=tmp/rereview-$n-rangediff.txt
fixes=tmp/rereview-$n-fixes.md
[[ -s $skeleton && -s $requests ]] || die "missing $skeleton or $requests; run steps 1 and 2 first"

base=$(jq -r .base "$skeleton")
head=$(jq -r .head "$skeleton")
# Reviewing any other tree would check the wrong code.
[[ $(git rev-parse HEAD) == "$head" ]] || die "HEAD $(git rev-parse HEAD) is not PR head $head"
git fetch -q origin "$base"

fix_commits=()
: >"$rangediff"
if [[ -n $from_override ]]; then
  from=$(git rev-parse --verify --quiet "$from_override^{commit}") || die "not a commit: $from_override"
  mapfile -t fix_commits < <(git rev-list --reverse --no-merges "$from..HEAD")
else
  mapfile -t oids < <(jq -r '[.[].reviewed_at | select(. != null)] | unique[]' "$requests")
  present=() missing=()
  for oid in "${oids[@]}"; do
    # A force-push can drop the reviewed commit from the branch; fetch by oid.
    git cat-file -e "$oid^{commit}" 2>/dev/null || git fetch -q origin "$oid" 2>/dev/null || true
    if git cat-file -e "$oid^{commit}" 2>/dev/null; then present+=("$oid"); else missing+=("$oid"); fi
  done
  for oid in "${missing[@]}"; do
    ids=$(jq -r --arg o "$oid" '[.[] | select(.reviewed_at == $o) | .id] | join(",")' "$requests")
    echo "rereview-fixes: reviewed commit $oid is gone ($ids); fix range is the whole PR" >&2
  done
  # A replacement commit cannot be matched to its original, and a reply names
  # fixes the author chose; neither is evidence. The whole PR misses no fix.
  if ((${#missing[@]})) || ((! ${#oids[@]})); then
    ((${#oids[@]})) || echo "rereview-fixes: no request has a reviewed_at; fix range is the whole PR" >&2
    echo "whole PR: no range-diff" >"$rangediff"
    from=$(git merge-base "origin/$base" HEAD)
    mapfile -t fix_commits < <(git rev-list --reverse --no-merges "$from..HEAD")
    ((${#fix_commits[@]})) || from=''
  else
    declare -A is_fix=()
    for oid in "${present[@]}"; do
      base_at_review=$(git merge-base "origin/$base" "$oid")
      printf '### reviewed at %s\n' "$oid" >>"$rangediff"
      git range-diff --no-color "$base_at_review..$oid" "origin/$base..HEAD" >>"$rangediff"
      # '>' is a new commit, '!' a changed one; '<' (dropped, or a stacked PR's
      # old base) and '=' are not fixes.
      while read -r sha; do
        is_fix[$(git rev-parse "$sha")]=1
      done < <(git range-diff --no-color "$base_at_review..$oid" "origin/$base..HEAD" |
        perl -ne 'print "$1\n" if /^\s*(?:\d+|-+):\s+\S+\s+[!>]\s+\d+:\s+([0-9a-f]{4,})\s/')
    done
    # Branch order, oldest first, so <from> is the parent of the oldest fix.
    while read -r sha; do
      [[ -n ${is_fix[$sha]:-} ]] && fix_commits+=("$sha")
    done < <(git rev-list --reverse --no-merges "origin/$base..HEAD")
    from=''
    if ((${#fix_commits[@]})); then
      from=$(git rev-parse --verify --quiet "${fix_commits[0]}^") || die "oldest fix commit ${fix_commits[0]} has no parent"
    fi
  fi
fi

{
  printf 'from: %s\nhead: %s\nbase: origin/%s\n\n## Fix commits\n\n' "${from:-none}" "$head" "$base"
  for sha in "${fix_commits[@]}"; do git log -1 --format='%h %s' "$sha"; done
  printf '\n## Files\n\n'
  for sha in "${fix_commits[@]}"; do git diff-tree --no-commit-id --name-only -r "$sha"; done | sort -u
} >"$fixes"

file_count=$(perl -ne '$f = 1 if /^## Files/; $c++ if $f && /\S/ && !/^##/; END { print $c + 0 }' "$fixes")
printf 'from: %s\nfix commits: %d\nfiles: %d\nfixes: %s\nrangediff: %s\n' \
  "${from:-none}" "${#fix_commits[@]}" "$file_count" "$fixes" "$rangediff"
