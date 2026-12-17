---
name: gemini-review
description: Use when asked to review a GitHub PR with Gemini, get a second opinion or adversarial review of a pull request or branch diff, the same review of the current git branch before a PR exists (no argument), or when invoked via /gemini-review <PR-url-or-number>. Supply a PR URL or number and Gemini reviews the full branch diff for security, performance, quality, and correctness.
---

# Gemini Review PR

## Overview

Consult Google Gemini Pro as an adversarial second-opinion reviewer of a GitHub pull request. You supply a PR URL or number; the skill gathers the PR metadata and full branch diff, assembles a combined adversarial-review + security-audit prompt biased at Claude's statistical blind spots, runs it through `gemini-review.sh`, and verifies the findings against the cited code and reports them.

This is the PR-scoped sibling of `consult-gemini`. Where `consult-gemini` reviews an arbitrary file set for an arbitrary question, this skill's input is exactly one PR and the deliverable is exactly a full-diff review.

**Frame it as Gemini *challenging* Claude, not reviewing fresh.** The Claude+Gemini pair covers ~91% of a 5-model debate ceiling because their misses barely overlap — Gemini is stronger on concurrency races, API compatibility, permission/authorization gaps, and structural critique; weaker on deep logic and data-structure lifecycle.

## When to Use

- "review PR 496 with gemini", "gemini review this PR", "second opinion on PR #123"
- `/gemini-review <url-or-number>`
- "review my branch", "second opinion on my branch", no argument: branch mode (§1a), for finished work with no PR yet.
- Before merging a substantial PR, to catch what Claude's own review misses.

**When NOT to use:**
- Changes made directly on the default branch, so branch mode has no base to diff against → use `consult-gemini` or a project review skill.
- Small targeted questions Claude can answer alone → answer directly.
- Deep logic bugs / data-structure lifecycle bugs → Claude outperforms Gemini alone; don't burn the call.

## Workflow

`gemini-review.sh`, next to this file, does every step but verification: argument parsing, gathering, prompt assembly, the `ask-gemini` run, and JSON extraction with one retry. Every step is mechanical, so a caller runs it with Bash and no model interprets anything before step 2. The script appends the full diff and, when the PR head is checked out, the full text of each changed file, so Gemini starts with every hunk and its surrounding code. Each tool call costs a model round trip, and Gemini pages files 60 to 150 lines per `read_file`: on a 15-file PR, inlining plus the template's tool-use rules cut model calls from 43-67 to 5-18 and time from 492-609 s to about 408 s. The rest is thinking: Flash Medium spends 35k to 55k thinking tokens per review (5 to 7 minutes) whatever the scope, so splitting one review into parallel narrower runs does not shorten it (measured: each part took 262-405 s).

### 1. Run the script

From the repo. Reviews take 5 to 7 minutes and a foreground Bash call stops at 10, so run it with `run_in_background: true`:

```bash
~/.claude/skills/gemini-review/gemini-review.sh [--nits] [--focus TEXT] [--settled FILE] [--findings-out PATH] [<pr-url|n> [<from>] | branch]
```

- No argument: run the script with no target. Do not look up the branch's PR and pass its number: the user asked for the working tree, uncommitted changes included.
- PR mode, `<pr-url|n>`: with the PR head checked out (HEAD equals `headRefOid`), the diff is `git diff origin/<base>...HEAD` and the changed files are inlined. Otherwise `gh pr diff` is the diff and no file is inlined, since the working tree would be stale. GitHub's diff API refuses a PR over 300 files, so such a PR needs its head checked out.
- Range mode, `<n> <from>`: `git diff <from> HEAD`, the PR's commits after `<from>`, such as a re-review of fix commits. Exits 1 unless the PR head is checked out.
- Branch mode, no target or `branch`: the current branch against `origin/HEAD`, uncommitted changes included. Untracked files are absent; `git add -N <path>` adds one.
- The PR body (branch mode: the commit messages) goes into the prompt verbatim, so Gemini reviews intent against implementation.
- Inlining skips lock files, generated EF code, docs and binaries. Files go inline until they total 300 KB; a file too big for what is left goes in as a path, and smaller later files still go inline. A diff over 200 KB goes in as a path.
- `--nits` asks for style nits as Low. `--focus` adds a reviewer focus line. `--settled` adds a file of requests and dropped findings from earlier review rounds. Gemini reports any it still sees a defect in, naming its id. `--findings-out` writes `[{file, line, quote, severity, claim, fix, dropped: null}]`, `quote` being Gemini's `evidence`.

Exit 2 is a usage error. Exit 1 prints its reason on stderr: an empty diff, a range without the PR head, an `ask-gemini` failure, or no valid JSON after one `--resume` retry. Stdout ends with `coverage:` (how the diff went in, files inlined and path only, noise skipped), then `capture:`, `json:`, `findings:`, `session:`, an optional `findings-out:` and `verdict:` lines. A follow-up round on the same review: `ask-gemini --resume <session>`.

A caller with other work to do runs it with Bash `run_in_background: true` and reads its stdout, about 6 lines, when it ends. A background run has no 10-minute foreground limit.

### 2. Integrate findings

Read records from the `json:` file with `jq`; each carries its own evidence and scenario. Verify each finding by opening its `file` and `line` in the saved diff (`tmp/<slug>.diff`) and mark it Confirmed, Refuted, or Could not confirm (say where you looked). A caller that verifies findings itself, such as `/triple-review`, takes the `--findings-out` file and skips this step. Report in this order: anything needing the user's decision first; then confirmed findings, each with one recommended next step; then the "Could not confirm" list. When presenting, point the user to the JSON file and list each finding's severity, location and claim instead of pasting the whole output. Don't implement unless asked.

## Prompt

The template lives in `gemini-review.sh`; each filled prompt is saved as `tmp/gemini-<slug>-prompt.txt`. Its debate rules and evidence-first finding schema are mandatory: they lift Gemini's detection rate and block its known "verdict-first" failure mode. Change the template in the script, never by hand per run.

## Common Mistakes

- **Picking Flash Low or `-e low` for speed.** It skips thinking (0 tokens) and finishes in 12 to 47 s, but on a re-review it returned "ship" while missing 3 of 4 confirmed findings, and on a small PR it missed the one confirmed bug. Flash Medium (the agy default) is the floor; Argon quota is limited.
- **Accepting findings unverified.** Open each cited file:line and mark it Confirmed, Refuted, or Could not confirm (step 2).
- **Range mode without the PR head checked out.** The script exits 1; check out the PR, do not fall back to PR mode, which reviews the whole PR again.
- **>3 debate rounds.** Gemini drifts in later rounds; start a fresh session for new scope.
