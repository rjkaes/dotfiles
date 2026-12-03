---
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

Run `~/.claude/commands/rereview-skeleton.sh <n>` from the repo root.
It saves the review threads, reviews and PR conversation to `tmp/rereview-<n>-raw.json` and `tmp/rereview-<n>-conversation.json`.
It writes `tmp/rereview-<n>-skeleton.json` from them and prints its counts. Read only the skeleton.
The skeleton drops threads with no reviewer comment and reviews with an empty body.
It strips HTML comments (bot fingerprints) and cuts a body past 4000 characters.
Fetch a cut body from its `url` only when the cut hides the request.

The author's replies in `threads[].comments` and any "review response checklist" in `conversation` name the fix commits.

Write `tmp/rereview-<n>-requests.json`: one JSON array, one object per request, with keys:

- `id`: R1, R2, ... in skeleton order: threads, reviews, conversation.
- `by`, `url`, `file`, `line`, `reviewed_at`, `thread_resolved`: copied from the skeleton entry. Null where the skeleton has none.
  A comment with two asks becomes two requests sharing its `url`.
- `kind`: `change` (a defect or requested edit) or `question`.
- `ask`: the request in one sentence, with its failure case if the reviewer gave one.
- `author_reply`: what the author says was done, with the commits they name. Null if no reply.

Requests come from every reviewer except the PR author, bots included.
Skip approvals with an empty body, and comments with no request (thanks, +1).
Run `jq empty` on the file and rewrite it until it passes.

## 3. Map the fix range

The working tree is already a checkout of the PR. Run no `gh pr checkout`.

- Fetch each `reviewed_at` oid: `git fetch origin <full-oid>`. A force-push may have removed it from the branch.
- Reviewed commit present: `git range-diff <base-at-review>..<reviewed_at> origin/<base>..HEAD` shows what changed since the review. `<base-at-review>` is `git merge-base origin/<base> <reviewed_at>`.
  In it, `>` and `!` lines are the fix range. A stacked PR's old base commits show as `<` with no match; they are not fixes.
- Reviewed commit gone: use the commits the author's replies name, matched to current commits by subject.
- `<from>`: the parent of the oldest fix-range commit, `git rev-parse <oldest>^`.
  An amended (`!`) commit moves `<from>` back to before it, so the diff never misses a fix.
- Write `from: <full oid>` as the first line of `tmp/rereview-<n>-fixes.md`, then the fix range (commits and files).

## 4. Run /triple-review on the fix range

Empty fix range: skip this step and report the request table alone.

Invoke the Skill tool with skill `triple-review`, args `<n>`. Follow it, with these changes:

- Skip its step 1 HEAD check: the working tree is already the PR.
  Still fetch the PR title and body, and paste them into each sub-agent prompt as its step 2 says.
- Scope is `<from>..HEAD`, `<from>` from `tmp/rereview-<n>-fixes.md`. Earlier rounds reviewed the code before `<from>`.
  The script leg's command ends `<n> <from>` instead of `<n>` (range mode); its `--findings-out` path keeps `<n>`. `code-review` gets `low`, scope `git diff <from> HEAD`. `ponytail:ponytail-review` gets `commits <from>..HEAD of PR #<n>`.
- Each skill-leg prompt also says: "Review the changes in `<from>..HEAD`. Read other code only to judge those changes. Report a defect outside them only when the changes cause it."
- Only the `code-review` prompt also says: "Read `tmp/rereview-<n>-requests.json`. For each request, check the current code does what it asked. Report a request not done, half done, or done in a way that breaks something as a finding, with the request `id` in `claim`. Also write `tmp/rereview-<n>-requests-check.json`: one JSON array, one object per request, keys `id`, `status` (`done`, `partial`, `not done`, `answered`), `file`, `line`, `note`. Run `jq empty` on it and rewrite it until it passes."
  Gemini is weaker on deep logic (its SKILL.md), and step 5 checks every request at HEAD again, so one sub-agent's ledger check is enough.
- Add the focus note, if any, to each skill-leg prompt, and to the script leg as `--focus <note>`, shell-quoted.
- Its step 4 report comes after this command's request table (step 5 below). Keep its numbering and its verdict rules.

## 5. Check the sub-agents' claims against the code

Open no code until all three sub-agents have returned. Their results do not settle a request. For every ledger entry, take its entry in `tmp/rereview-<n>-requests-check.json` and every finding whose `claim` names its `id`, open the code at HEAD, check each claim, and decide:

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
2. The `/triple-review` report, numbered as it numbers findings. Mark each finding `fix range` when its line is in a commit from `tmp/rereview-<n>-fixes.md`, else `pre-existing`.
3. End with one verdict line:
   - `Verdict: Ship.` when every request is `Resolved`, `Resolved differently` and closed, or `Answered`, and no Must fix finding remains.
   - Otherwise `Verdict: <ids and numbers> first.`, naming the open requests and the findings to fix (`R2, 3 and 5 first.`).
