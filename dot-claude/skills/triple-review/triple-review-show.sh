#!/usr/bin/env bash
# Prints numbered line ranges of repo files, the way triple-review-merge.sh
# prints its windows. Verification opens code through this script: a Read of
# a repo file adds every .claude/rules file whose paths match it to the main
# agent's context (131 KB in one /cr run), and the main agent writes no code.
set -euo pipefail

usage() {
  echo "usage: ${0##*/} <file>:<line>[-<line>]..." >&2
  echo "  <file>:<n> prints line n; <file>:<from>-<to> prints that range." >&2
  exit 2
}
(($#)) || usage

status=0
for spec in "$@"; do
  [[ $spec =~ ^(.+):([1-9][0-9]*)(-([1-9][0-9]*))?$ ]] || usage
  file=${BASH_REMATCH[1]} from=${BASH_REMATCH[2]} to=${BASH_REMATCH[4]:-${BASH_REMATCH[2]}}
  ((from <= to)) || usage
  if [[ ! -f $file ]]; then
    echo "== $file: not a file ==" >&2
    status=1
    continue
  fi
  printf '== %s:%s-%s ==\n' "$file" "$from" "$to"
  FROM=$from TO=$to perl -ne '
    printf("%6d  %s", $., $_) if $. >= $ENV{FROM};
    last if $. >= $ENV{TO};
    END { print "  (file ends at line $.)\n" if $. < $ENV{TO} }' -- "$file"
done
exit "$status"
