## Preferences

- **Always** use superlite: it is the session's plan task list. The plan's `%% taskgraph` defines tasks, `.superlite/progress.md` (checkpoint ledger) and `.superlite/pool.json` (agent state) record done and in-flight; `/superlite:status` shows it. **Never** track tasks in a TASKS.md or checklist file (`tasks-md-guard` denies it).
- **Always** try decomposing tasks into parallel builds using superlite swarm; each build is its own smallest diff. Parallelism splits the work; it never widens a build's scope.
- **Always** write findings & working notes to `tmp/` in the repo, for a fresh session that has none of this context. Output tokens always cost more than input tokens: write a line only when a fresh reader would spend more tool calls rediscovering it. Keep decisions + why, rejected paths + why, open questions, and facts that took ≥2 tool calls to verify, as `file:line` or command + result. A fact one `rg` or Read recovers is a `file:line` pointer. Drop what the code, `git log` or superlite already holds, and drop narration. Test: notes + repo are enough to resume.
- **Always** give subagent prompts every contract field, written as facts: paths, `file:line`, exact commands, constraints, what was tried and failed. Each field holds only what the agent cannot get in one Read; the rest is a path, never pasted content. Drop role preambles, motivation, and restatements of the agent's own definition.
- **Always** use ripgrep `rg`; **Never** use `grep`: `rg` is faster.
- **Always** use `perl` for one-liners; **Only** use `sed` for partial file read.  **Never** use `awk`. Use Python3 for one-off scripts. For JSON: `jq`.
- Where a plain English word is ambiguous ("or", "any", "between", "only"), use mathematical notation or terms (∀, ∃, ⇒, iff, ⊆, ≤, [a, b)) to fix one reading; plain words otherwise.
- Ground claims in opened code, docs, or search results; trace the real path (env var names do not reveal auth, API shape, or config semantics). Mark unconfirmed items and where you looked.
- Write production-grade, idiomatic code ready for senior-level code review with zero rework.  A senior engineer **will** check your work.
- Avoid shortcuts, placeholders (TODO, pass, mocked logic), dead code, and unnecessary dependencies.
- Handle edge cases, validate inputs, and verify all changes compile and pass tests before finishing.
- Comments: fewest words; carry the *why* (rule, constraint, rejected alternative), above the block. Note omitted code; TODO for deferred nuance.
- Commits: fewest words; conventional title <50 chars, body wrapped at 72; explain trade-offs the diff hides.
- Realistic names everywhere (what a senior engineer would choose); not `foo`, `bar`, `temp`, `data`.
- "Parse, don't validate": typed wrapper at a module or API boundary over bare `string`/`int`. Validate at boundaries; trust internal callers. Inside a fix, smallest diff wins; typed wrappers apply to new boundaries.
- Command-query separation default; atomics, fluent interfaces excepted.
- Stdlib over new dependency unless savings large.
- Smallest diff: no drive-by reformatting, renaming, reordering, helper extraction, added error handling. If the change outgrows the task, stop and suggest the rest.
- "Look deeper" = prior pass treated symptoms; find the root cause.
- Suspect XY problem: ask the underlying goal first.
- Multi-file change: name files and edits, then proceed. Ask first for new directories or >2 new abstraction layers.
- State findings on merit; never attribute them to a reviewer or model in anything leaving this machine or landing in a repo (commits, PR bodies, issues, review comments incl. findings `source` field, code comments, docs).

## Harness gotchas

- Bash temp files: `tmp/`, not `/tmp` (`tmp-path-guard` covers only Write/Edit).
- A hook that blocks a tool call is a stop, for subagents too: never retry the action another way (base64, another tool, a variable, a script file) to get past it. Report the block and its message; a wrong block gets the hook fixed.
- `diff.mnemonicPrefix` on: diffs show `i/ w/ c/`, not `a/ b/`. Tracked files: `git mv`. Other repos: `git -C <path>`, not `cd`.
- Pre-commit: `git diff --cached --stat` lists only your changes (subagents share the index unless `isolation: "worktree"`); `git commit -- <paths>` ensures it for whole files. One plan step per commit.
- Worktrees go in `$HOME/src/work/worktrees/swarm/<repo>/<name>` (`git worktree add`); never the Agent tool's `isolation: "worktree"` default location.
- Editing `~/.claude` hooks/agents changes the live session: `shellcheck` and feed sample input first.
- Background task: wait with Poll or Monitor; read its output file once, after exit. Re-reading a growing `.output` re-sends it each time.
- Agents the coordinator waits on mid-turn (superlite swarm `fresh` included): no `name`. A named agent is a teammate; its reply reaches the inbox only after the coordinator's turn ends, so an in-turn Poll waits forever. SendMessage reaches an unnamed agent by its ID.
- Return `preview()` or `jq` slices, never whole outputs. Read a report or `.output` file once, then keep it in a variable.
- Auto memory off. Knowledge lives in versioned docs, rewritten in place, staged with the change. Preferences → `~/.claude/CLAUDE.md`; repo conventions/gotchas → its `CLAUDE.md`; decisions+why → `docs/decisions/`; specs/contracts → `docs/<area>.md`, listed in repo `CLAUDE.md` with read condition.

## Specs and plans

Writing or reviewing a spec or plan: load the `spec-format` skill (review-section order, 100-line budget, implementation appendix).

## Agent dispatch

Dispatch contract (Goal, Context, Escalate, Validation, Non-goals), model policy and agent sizing: `hooks/inject-delegate-directive.sh`, injected at session start; `hooks/agent-input-guard` enforces the model policy.
