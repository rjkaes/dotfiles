---
name: rereview
description: Re-review a PR after fixes. Checks each requested change was made correctly, then runs /triple-review for new issues
argument-hint: <pr-number> [focus note]
---

Re-review PR #$ARGUMENTS after the author's fixes.
Two questions: was each requested change made correctly, and did the fixes add new issues?
Change no code. Post nothing to GitHub.

## 1. Parse the arguments

- The first word of `$ARGUMENTS` is the PR number, `<n>` below. The rest is an optional focus note.
- `<n>` missing or not a number: ask for it once and stop.
- Pass only `<n>` to commands and file names. Extra words break `/triple-review`'s file paths.

## 2. Build the request ledger

Run `~/.claude/skills/rereview/rereview-skeleton.sh <n>` from the repo root.
It saves the review threads, reviews and PR conversation to `tmp/rereview-<n>-raw.json` and `tmp/rereview-<n>-conversation.json`.
It writes `tmp/rereview-<n>-skeleton.json` from them and prints its counts. Read only the skeleton.
The skeleton drops threads with no reviewer comment and reviews with an empty body.
It strips HTML comments (bot fingerprints) and cuts a body past 4000 characters.
Fetch a cut body from its `url` only when the cut hides the request.

The author's replies in `threads[].comments` and any "review response checklist" in `conversation` name the fix commits.

Write `tmp/rereview-<n>-asks.jsonl`: one compact JSON object per line, one line per request, nothing else.
Example line: `{"src":"S3","kind":"change","ask":"...","reply":"..."}`

- `src`: the skeleton entry's id. A comment with two asks gets two lines with the same `src`.
- `kind`: `change` (a defect or requested edit) or `question`.
- `ask`: the request in one sentence, with its failure case if the reviewer gave one.
- `reply`: what the author says was done, with the commits they name. Null if no reply.

Requests come from every reviewer except the PR author, bots included.
Skip approvals with an empty body, and comments with no request (thanks, +1).

Run `~/.claude/skills/rereview/rereview-ledger.sh <n>`. It copies `by`, `url`, `file`, `line`, `reviewed_at` and `thread_resolved` from the skeleton and numbers the requests R1, R2, ... in skeleton order.
It writes `tmp/rereview-<n>-requests.json` and prints the request count and the sources with no request. Check that list for a missed request.
An error names the bad asks line: fix that line and rerun.
Never Read or Write `requests.json` whole; it can run to hundreds of lines. Query it with `jq -c`, such as `jq -c '.[] | [.id, .by, .file, .line, .ask]'`.

## 3. Map the fix range

The working tree is already a checkout of the PR. Run no `gh pr checkout`.

Run `~/.claude/skills/rereview/rereview-fixes.sh <n>`. It prints only a summary: `from:`, the fix commit and file counts, and two paths.

- It fetches each `reviewed_at` commit, since a force-push may have dropped it, and runs `git range-diff` against it.
  New (`>`) and changed (`!`) commits are the fix range. `<` lines, such as a stacked PR's old base commits, are not fixes.
- `<from>` is the parent of the oldest fix commit, so an amended commit moves it back and the diff misses no fix.
- `tmp/rereview-<n>-fixes.md` holds `from:`, the fix commits and their files. `tmp/rereview-<n>-rangediff.txt` holds the raw range-diff; read it only when a fix's scope is unclear.
- A warning that a reviewed commit is gone names its requests. Their fixes may predate `<from>`.
- Exit 3, every reviewed commit gone: match the commits the author's replies name to current commits by subject, and rerun with `--from <parent of the oldest>`.
- `from: none`: the fix range is empty.

## 4. Run /triple-review on the fix range

Empty fix range: skip this step and report the request table alone.

Invoke the Skill tool with skill `triple-review`, args `<n>`. Follow it, with these changes:

- Skip its step 1 HEAD check: the working tree is already the PR.
  Still run its step 1 script: the reviewers read its PR file, and `code-review` needs `base:`. Ignore its `head:` line.
- Scope is `<from>..HEAD`, `<from>` from `tmp/rereview-<n>-fixes.md`. Earlier rounds reviewed the code before `<from>`.
  The script leg's command ends `<n> <from>` instead of `<n>` (range mode); its `--findings-out` path keeps `<n>`. `code-review` gets `low`, scope `git diff <from> HEAD`. `ponytail:ponytail-review` gets `commits <from>..HEAD of PR #<n>`.
- Each skill-leg prompt also says: "Review the changes in `<from>..HEAD`. Read other code only to judge those changes. Report a defect outside them only when the changes cause it."
- Only the `code-review` prompt also says: "Read `tmp/rereview-<n>-requests.json`. For each request, check the current code does what it asked. Report a request not done, half done, or done in a way that breaks something as a finding, with the request `id` in `claim`. Also write `tmp/rereview-<n>-requests-check.json`: one JSON array, one object per request, keys `id`, `status` (`done`, `partial`, `not done`, `answered`), `file`, `line`, `note`. Run `jq empty` on it and rewrite it until it passes."
  Gemini is weaker on deep logic (its SKILL.md), and step 5 checks every request at HEAD again, so one sub-agent's ledger check is enough.
- Add the focus note, if any, to each skill-leg prompt, and to the script leg as `--focus <note>`, shell-quoted.
- Its step 3 merge command adds `--fixes tmp/rereview-<n>-fixes.md`. Each finding then carries `[fix range]` or `[pre-existing]`: git blame of its cited line against the fix commits.
  `[uncommitted]` or `[no blame]` (line past the end, file gone): place the finding by hand.
- Its step 4 report comes after this command's request table (step 5 below). Keep its numbering and its verdict rules.

## 5. Check the reviewers' claims against the code

Open no code until all three reviewers have returned. Their results do not settle a request.
Run `~/.claude/skills/rereview/rereview-check.sh <n>`. For every ledger entry it prints the ask, the author's reply, its `requests-check.json` entry, every finding whose `claim` names its `id`, and the code around the checked line (else the review-time line).
It also lists requests with no check: check those from the code yourself. Open more code, with `Read` and `offset`/`limit`, only when a claim depends on code outside the window.
Check each claim and decide:

- `Resolved`: the code does what was asked, and the reviewer's failure case can no longer happen. Name the test that pins it, or say none does.
- `Partial`: part done. Say which part is missing.
- `Not resolved`: unchanged, or the author's reply claims a fix the code does not contain.
- `Resolved differently`: the author took another route. Say whether it closes the failure case.
- `Answered`: a question with an answer. Check each factual claim in the answer against the code (`file:line`); a claim the code contradicts makes it `Not resolved`.
- `Regressed`: the fix broke something else. This also becomes a numbered finding.

A thread marked resolved on GitHub proves nothing. Check the code.
Where the author cites a test, open it and confirm it asserts the reviewer's failure case.
Where a fix lives in another PR, check that PR is merged into the base and the code is at HEAD.

## 6. Report

1. Request table: `id | by | ask | status | evidence (file:line, commit, test)`, one row per ledger entry.
2. The `/triple-review` report, numbered as it numbers findings. Mark each finding `fix range` or `pre-existing` from its merge-script tag (step 4).
3. End with one verdict line:
   - `Verdict: Ship.` when every request is `Resolved`, `Resolved differently` and closed, or `Answered`, and no Must fix finding remains.
   - Otherwise `Verdict: <ids and numbers> first.`, naming the open requests and the findings to fix (`R2, 3 and 5 first.`).
