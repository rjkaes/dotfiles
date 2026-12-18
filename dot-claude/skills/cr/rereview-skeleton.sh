#!/usr/bin/env bash
# Builds tmp/rereview-<n>-skeleton.json for /cr re-review step 2: every review
# thread, review and PR comment, each with a source id S<k>, trimmed so the model reads
# the requests without bot boilerplate. Run from the PR's repo root.
# Each comment's role is reviewer, author or steward. The Claude PR Steward
# bot pushes fixes and replies for the author, so its comments are replies,
# never requests; the same bot's code reviews lack its marker and stay reviewer.
# GraphQL and jq programs below use $ variables of their own, not shell ones.
# shellcheck disable=SC2016
set -euo pipefail
# shellcheck source=SCRIPTDIR/../gemini-review/gh-quiet.sh
source "${BASH_SOURCE[0]%/*}/../gemini-review/gh-quiet.sh"

usage() { echo "usage: ${0##*/} <pr-number>" >&2; exit 2; }
[[ $# -eq 1 && $1 =~ ^[1-9][0-9]*$ ]] || usage
n=$1

mkdir -p tmp
raw=tmp/rereview-$n-raw.json
conversation=tmp/rereview-$n-conversation.json
skeleton=tmp/rereview-$n-skeleton.json

# One connection per paginated query: gh's --paginate follows a single
# pageInfo. --slurp gives an array of pages, joined into the raw shape the
# jq below reads. 50 comments per thread is a fixed cap; a longer thread
# gets a warning on stderr.
threads_pages=$(gh api graphql --paginate --slurp -F owner='{owner}' -F repo='{repo}' -F n="$n" -f query='
query($owner: String!, $repo: String!, $n: Int!, $endCursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $n) {
      reviewThreads(first: 100, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          isResolved isOutdated path line originalLine
          comments(first: 50) { totalCount nodes {
            author { __typename login } createdAt url body commit { oid } originalCommit { oid }
          } }
        }
      }
    }
  }
}')
reviews_pages=$(gh api graphql --paginate --slurp -F owner='{owner}' -F repo='{repo}' -F n="$n" -f query='
query($owner: String!, $repo: String!, $n: Int!, $endCursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $n) {
      author { login } headRefOid baseRefName
      reviews(first: 100, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes { author { __typename login } state submittedAt url commit { oid } body }
      }
    }
  }
}')
jq -n --argjson threads "$threads_pages" --argjson reviews "$reviews_pages" '
($reviews[0].data.repository.pullRequest | {author, headRefOid, baseRefName}) + {
  reviewThreads: {nodes: [$threads[].data.repository.pullRequest.reviewThreads.nodes[]]},
  reviews: {nodes: [$reviews[].data.repository.pullRequest.reviews.nodes[]]}
} | {data: {repository: {pullRequest: .}}}' >"$raw"

jq -r '.data.repository.pullRequest.reviewThreads.nodes[]
  | select(.comments.totalCount > 50)
  | "warning: thread \(.comments.nodes[0].url) has \(.comments.totalCount) comments; only the first 50 are read"' \
  "$raw" >&2

# --paginate prints one JSON array per page; --slurpfile plus add joins them.
gh api --paginate "repos/{owner}/{repo}/issues/$n/comments" >"$conversation"

# Bodies lose HTML comments (bot fingerprints) and stop at 4000 chars, with
# a marker naming the full length so the reader knows to fetch the url.
jq --slurpfile conv "$conversation" '
def trim_body:
  (. // "") | gsub("<!--[\\s\\S]*?-->"; "")
  | if length > 4000 then .[0:4000] + "\n[cut at 4000 of \(length) chars; full text at url]" else . end;
# Every steward comment has a footer linking #pr-steward; trim_body strips its HTML marker.
def role($a; $login; $bot; $raw):
  if $bot and (($raw // "") | test("pr-steward")) then "steward"
  elif $login == $a then "author" else "reviewer" end;
.data.repository.pullRequest as $pr | $pr.author.login as $a | {
  author: $a, head: $pr.headRefOid, base: $pr.baseRefName,
  threads: [$pr.reviewThreads.nodes[]
    | (.comments.nodes | map(. + {role: role($a; .author.login; .author.__typename == "Bot"; .body)})) as $all
    | ($all | map(select(.role == "reviewer"))) as $rev
    | select($rev | length > 0)
    | {by: $rev[0].author.login, url: $rev[0].url, file: .path, line: (.line // .originalLine),
       reviewed_at: $rev[0].originalCommit.oid, thread_resolved: .isResolved, outdated: .isOutdated,
       comments: [$all[] | {by: .author.login, role, at: .createdAt, body: (.body | trim_body)}]}],
  reviews: [$pr.reviews.nodes[]
    | select(role($a; .author.login; .author.__typename == "Bot"; .body) == "reviewer" and (.body | length) > 0)
    | {by: .author.login, url, state, reviewed_at: .commit.oid, body: (.body | trim_body)}],
  conversation: [($conv | add // [])[]
    | {by: .user.login, role: role($a; .user.login; .user.type == "Bot"; .body),
       url: .html_url, at: .created_at, body: (.body | trim_body)}]
}
# S ids, in skeleton order, let the model name a source without copying it.
| (.threads | length) as $t | (.reviews | length) as $r
| .threads |= [to_entries[] | {src: "S\(.key + 1)"} + .value]
| .reviews |= [to_entries[] | {src: "S\(.key + 1 + $t)"} + .value]
| .conversation |= [to_entries[] | {src: "S\(.key + 1 + $t + $r)"} + .value]
' "$raw" >"$skeleton"

jq -r --arg path "$skeleton" \
  '"\($path): \(.threads | length) threads, \(.reviews | length) reviews, \(.conversation | length) comments, \([.threads[].comments[], .conversation[] | select(.role == "steward")] | length) steward"' "$skeleton"
