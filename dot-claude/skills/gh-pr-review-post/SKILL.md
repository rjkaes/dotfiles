---
name: gh-pr-review-post
description: Use when posting inline review comments to a GitHub PR - a batch of file/line-anchored findings submitted as one review. Covers the findings JSON schema, verdict derivation, and out-of-hunk fallback for the ~/bin/gh-pr-review-post script. Read this instead of hand-rolling `gh api .../pulls/N/comments` calls.
---

# gh-pr-review-post

Posts a whole review (body + every inline comment) in a single
`POST /repos/{owner}/{repo}/pulls/{N}/reviews` call. Do not use
`gh api .../pulls/N/comments` for review findings: each such call spawns its own
orphan review record on the PR.

## Voice (load first)

Before writing any finding or summary, invoke the Skill tool with skill
`github-voice`. A subagent without the Skill tool reads
`~/.claude/skills/github-voice/SKILL.md` and `phrasings.md`. The voice sets
wording only. The schema, the alert boxes, the verdict and the order of
`detail` below stay as written; its "Via gh-pr-review-post" section maps one
to the other.

## Invocation

```bash
gh-pr-review-post <pr-ref> [options] < findings.json
```

`<pr-ref>` is a PR URL, `owner/repo#N`, or a bare `N` (resolved against the
current repo).

Findings arrive on **stdin only**. Write them to a file first:

```bash
gh-pr-review-post 4821 --summary tmp/review-body.md < tmp/findings.json
```

Never heredoc or `echo`-pipe the JSON. The permission layer turns that into an
interactive prompt a sub-agent cannot answer.

## Findings schema

JSON array. Per object:

| key | type | required | meaning |
|---|---|---|---|
| `file` | string | yes | path relative to repo root |
| `line` | integer | yes | end line, 1-based |
| `start_line` | integer | no | start of a multi-line range |
| `side` | string | no | `RIGHT` (default) or `LEFT` for removed lines |
| `type` | string | yes | `praise` `nitpick` `suggestion` `issue` `todo` `question` `thought` `chore` `note` |
| `description` | string | yes | single line; a newline is a hard validation error |
| `detail` | string | no | multi-line elaboration, rendered below the header |

Do not pre-prefix `description` with the type. The script renders a
GitHub alert box per type (`issue` CAUTION, `todo`/`chore` WARNING,
`suggestion`/`nitpick` TIP, `question` IMPORTANT, others NOTE, `praise`
none) headed `🔴 **issue (blocking):** description`, with `detail` inside
the box; prefixing yourself doubles it.

A `question` is headed `❓ **question for @<author> (please reply):**`, and
the review body opens with `@<author>, N questions need your answer:` and
one `file:line` bullet per question. Never write the mention yourself. On
the viewer's own PR there is no mention. Write `detail` as plain markdown: the
script adds the `> ` quoting, and a ```` ```suggestion ```` block inside
still renders as a suggested change.

Example:

```json
[
  {
    "file": "src/billing/invoice_totals.rb",
    "line": 88,
    "start_line": 84,
    "type": "issue",
    "description": "Tax is applied before the volume discount, inflating every tiered invoice",
    "detail": "`apply_tax` runs at line 84 but `apply_discount` at line 91..."
  }
]
```

## Writing the comments

An LLM implements each comment. Give every fact it needs and no extra words.

- `description` states the defect as its effect, ≤ 15 words: "Tax is
  applied before the discount, so tiered invoices are overcharged".
- `detail`, ≤ 80 words plus code, in order:
  1. Current: the symbol and its line.
  2. Failure: one concrete input and the wrong result. "Best practice"
     with no consequence is not a reason.
  3. Fix: the exact change. For a few lines on a `RIGHT`-side range, a
     ```` ```suggestion ```` block (a one-click commit replacing
     `start_line`..`line`), else code. List every other instance of the
     pattern as `file:line`.
  4. Test: the assertion that proves the fix.
  5. Concept: one sentence with its searchable name (off-by-one, N+1
     query), plus an official doc link when one exists.
  Cut a part that adds nothing.
- No hedge that leaves the fix open ("maybe consider", "you could").
- `praise` names what works and why, so the pattern gets repeated.
- `question` says what prompted it and what changes for each answer: "If
  the client retries, delete this loop." A question for the author is
  always type `question`: the script adds the mention.
- `nitpick` marks itself optional and still gives the reason.
- Skip "just", "simply", "obviously": they tell the reader a gap is their fault.

Example `detail` (rendered as markdown below the header):

```markdown
`apply_tax` (line 84) runs before `apply_discount` (line 91). A $1,000
order with a $100 discount and 13% tax bills $1,030. It should bill $1,017.

Fix: call `apply_discount` first, then pass its result to `apply_tax`.
Same order in `credit_note.rb:52`.

Test: assert that order totals $1,017.

A discount lowers the taxable base, so step order is a business rule.
```

## Verdict

Derived unless `--event` overrides it:

- any `issue` / `todo` / `chore` → `REQUEST_CHANGES`
- any `question`, none blocking → `COMMENT` (an approval lets the author merge unanswered)
- findings present, none blocking, no `question` → `APPROVE`
- empty array → `COMMENT` (requires `--summary` or `--summary-text`)

If the viewer authored the PR, `REQUEST_CHANGES` is auto-downgraded to `COMMENT`
with a note appended to the body; GitHub forbids self-request-changes. Suppress
self-`APPROVE` yourself, the script does not.

## Options

- `--summary FILE` / `--summary-text S` - review body (mutually exclusive)
- `--event APPROVE|REQUEST_CHANGES|COMMENT` - override the derived verdict
- `--commit-sha SHA` - override head SHA
- `--dry-run` - print the payload, hit no network, skip every guard
- `--no-fallback` - fail on out-of-hunk findings instead of demoting them
- `--allow-duplicate` - no-op; duplicates are always allowed (the prior-comment guard never runs)

## Exit codes and their gotchas

**exit 1 with "outside diff hunks".** Only reachable with `--no-fallback`. By
default such findings are silently demoted into an "Out-of-diff findings" section
of the review body, one `file:line` heading plus alert box each, with a warning on stderr. A finding is
in-hunk when its **end** `line` falls inside a hunk on the matching `side`; the
script parses `@@` headers from `/pulls/N/files` to decide. If hunk fetching
fails it proceeds without pre-validation and lets the API arbitrate.

**exit 1 on 422.** Stderr carries mapped hints for self-approve, self-request-changes,
and line-not-in-diff. A line-not-in-diff 422 usually means `--commit-sha` does not
match the PR head.

## Workflow

1. Load `github-voice`. Collect findings, write to `tmp/findings.json` (project-local `tmp/`, not `/tmp`).
2. `--dry-run` first on anything nontrivial; it validates the schema and prints
   the exact payload.
3. Post for real. Non-zero exit means nothing was posted, the submit is atomic.
