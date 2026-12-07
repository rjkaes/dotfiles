#!/usr/bin/env bash
# Gathers /cr's intent and architecture inputs for PR #<n> into
# tmp/cr-<n>-context.md: ticket ids, size by directory, dependency and
# migration changes, and the repo's decision and spec docs. Prints only a
# summary; the architecture sub-agent reads the file. Run from the repo root
# with the PR head checked out.
set -euo pipefail
# shellcheck source=SCRIPTDIR/../gemini-review/gh-quiet.sh
source "${BASH_SOURCE[0]%/*}/../gemini-review/gh-quiet.sh"

[[ $# -eq 1 && $1 =~ ^[1-9][0-9]*$ ]] || { echo "usage: ${0##*/} <pr-number>" >&2; exit 2; }
n=$1
die() { echo "cr-context: $1" >&2; exit 1; }
mkdir -p tmp
out=tmp/cr-$n-context.md

meta=$(gh pr view "$n" --json title,body,author,baseRefName,headRefName,headRefOid)
field() { jq -r "$1" <<<"$meta"; }
[[ $(git rev-parse HEAD) == "$(field .headRefOid)" ]] || die "HEAD is not PR #$n's head; check it out first"
base=$(field .baseRefName)
git fetch -q origin "$base"
# Three dots: the PR's own changes since it left the base.
range=origin/$base...HEAD
author=$(field .author.login)
whose=other
[[ $author == "$(gh api user -q .login)" ]] && whose=you

# ClickUp: CU-<id> (the GitHub integration's form) and task URLs anywhere;
# custom ids (DEV-1234) only in the branch and title, since a body holds
# look-alikes; the standards below look like custom ids too. Chat URLs end
# in a message id and do not match the /t/ form. Ids on a body line starting
# "Deferred:" are work this PR leaves, not its intent: they print apart, and
# an id that is also a ticket elsewhere stays a ticket.
found=$(BRANCH=$(field .headRefName) TITLE=$(field .title) BODY=$(field '.body // ""') perl -e '
  my (%seen, @found);
  sub add { my ($id, $where) = @_; push @found, "$id ($where)" unless $seen{lc $id}++ }
  sub ids {
    my $text = shift; my @ids;
    push @ids, $1 while $text =~ /\bCU-([0-9a-z]+)\b/gi;
    push @ids, $1 while $text =~ m{app\.clickup\.com/t/(?:\d+/)?([A-Za-z0-9-]+)}g;
    @ids;
  }
  my $deferred_text = "";
  for my $where (qw(branch title body)) {
    my $text = $ENV{uc $where};
    if ($where eq "body") {
      my $kept = "";
      for (split /^/, $text) { if (/^\s*Deferred:/) { $deferred_text .= $_ } else { $kept .= $_ } }
      $text = $kept;
    }
    add($_, $where) for ids($text);
    next if $where eq "body";
    while ($text =~ /\b([A-Z][A-Z0-9]*)-([0-9]+)\b/g) {
      add("$1-$2", "$where, custom id shape") unless $1 =~ /^(UTF|SHA|MD|ISO|RFC|CVE|ES|TLS|SSL|HTTP|AES|RSA|UTC|GMT|X)$/;
    }
  }
  print "$_\n" for @found;
  my %deferred_seen;
  for my $id (ids($deferred_text)) {
    print "deferred\t$id (body, deferred)\n" unless $seen{lc $id} || $deferred_seen{lc $id}++;
  }')
tickets=$(perl -ne 'print unless /^deferred\t/' <<<"$found")
deferred=$(perl -ne 's/^deferred\t// and print' <<<"$found")

mapfile -t changed < <(git diff --name-only --no-renames "$range")
manifest_re='(^|/)(package\.json|[^/]+\.csproj|Directory\.Packages\.props|packages\.config|go\.mod|requirements[^/]*\.txt|pyproject\.toml|Gemfile|Cargo\.toml|composer\.json|pom\.xml|build\.gradle(\.kts)?)$'
migration_re='(^|/)([Mm]igrations?|db/migrate)/|\.sql$'
manifests=() migrations=()
for f in "${changed[@]}"; do
  [[ $f =~ $manifest_re ]] && manifests+=("$f")
  # EF designer and snapshot files repeat the migration they belong to.
  [[ $f =~ $migration_re && ! $f =~ (\.Designer\.cs|ModelSnapshot\.cs)$ ]] && migrations+=("$f")
done
mapfile -t docs < <(git ls-files -- 'docs/*.md' 'adr/*.md' 'CLAUDE.md' 'AGENTS.md')

{
  printf '# PR #%s: %s\n\nauthor: %s (%s)\nbase: %s\nbranch: %s\n' \
    "$n" "$(field .title)" "$author" "$whose" "$base" "$(field .headRefName)"

  printf '\n## Tickets\n\n'
  if [[ -n $tickets ]]; then
    printf '%s\n' "$tickets"
  else
    echo 'none found in the branch, title or body'
  fi

  printf '\n## Deferred tickets\n\n'
  if [[ -n $deferred ]]; then
    printf '%s\n' "$deferred"
  else
    echo 'none'
  fi

  printf '\n## Size\n\n'
  git diff --numstat --no-renames "$range" | perl -ne '
    chomp; my ($added, $deleted, $path) = split /\t/;
    # Binary files show "-" counts.
    $added = 0 if $added eq "-"; $deleted = 0 if $deleted eq "-";
    my @parts = split m{/}, $path;
    my $dir = @parts > 2 ? "$parts[0]/$parts[1]" : @parts == 2 ? $parts[0] : ".";
    $add{$dir} += $added; $del{$dir} += $deleted; $files{$dir}++;
    $total_add += $added; $total_del += $deleted; $count++;
    END {
      printf "%d files, +%d -%d\n\n", $count, $total_add, $total_del;
      printf "%6s %6s %4s  %s\n", "+" . $add{$_}, "-" . $del{$_}, $files{$_}, $_
        for sort { $add{$b} + $del{$b} <=> $add{$a} + $del{$a} } keys %add;
    }'

  printf '\n## Dependency manifests\n'
  ((${#manifests[@]})) || printf '\nnone changed\n'
  for f in "${manifests[@]}"; do
    printf '\n### %s\n\n' "$f"
    # Changed lines only; 80 is plenty to spot an added or bumped package.
    git diff "$range" -- "$f" | perl -ne 'next if /^(\+\+\+|---) /; next unless /^[+-]/; if (++$c > 80) { print "... more lines: git diff\n"; exit } print'
  done

  printf '\n## Migrations\n\n'
  if ((${#migrations[@]})); then printf '%s\n' "${migrations[@]}"; else echo 'none'; fi

  printf '\n## Decisions and specs\n\n'
  ((${#docs[@]})) || echo 'none in docs/, adr/, CLAUDE.md or AGENTS.md'
  for f in "${docs[@]}"; do
    title=$(perl -ne 'if (/^#\s+(.+)/) { print $1; exit }' -- "$f")
    mark=''
    for c in "${changed[@]}"; do [[ $c == "$f" ]] && { mark=' [changed in this PR]'; break; }; done
    printf '%s: %s%s\n' "$f" "${title:-untitled}" "$mark"
  done

  printf '\n## Changed files\n\n'
  git diff --name-status --no-renames "$range"
} >"$out"

ticket_list=none
[[ -z $tickets ]] || ticket_list=$(perl -0777 -pe 's/\n(?=.)/, /g' <<<"$tickets")
printf 'context: %s\nauthor: %s (%s)\ntickets: %s\nfiles: %d, manifests: %d, migrations: %d, docs: %d\n' \
  "$out" "$author" "$whose" "$ticket_list" \
  "${#changed[@]}" "${#manifests[@]}" "${#migrations[@]}" "${#docs[@]}"
