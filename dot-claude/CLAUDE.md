## Working notes

- Write `tmp/<topic>.md` in the repo before ending a turn that made ≥ 30 tool calls, and before a handoff or compaction. A fresh session must be able to resume from it.
- Record what takes ≥ 2 tool calls to rediscover: decisions+why, rejected paths+why, open questions, command+result.
- Cite single-Read or `rg` facts as `file:line`. Omit narration and anything already in code, `git log`, or superlite.

## Docs

- Load the `spec-format` skill before writing or reviewing a spec or plan.
- Auto memory is off. Update the versioned doc in place and stage it with the change:
  - preferences → `~/.claude/CLAUDE.md`
  - repo rules and gotchas → repo `CLAUDE.md`
  - decisions+why → `docs/decisions/`
  - specs and contracts → `docs/<area>.md`, indexed in repo `CLAUDE.md` with a read trigger

## Communication

These rules override output styles.

- Ground claims in opened code, docs, or search results. Trace real paths: an env var's name does not prove its semantics.
- Mark each unconfirmed item and say where you looked.
- Write ranges as `[a, b)`, bounds as `≤`/`≥`, conditions as `⇒`/`iff`, quantifiers as `∀`/`∃`, subsets as `⊆`. Plain "or", "any", "between", "only" leave edges and scope open. Example: "at most 50 rows, between 1 and 9" → "≤ 50 rows, [1, 9]".
- State findings on merit. Never attribute one to a reviewer or model in a commit, PR, issue, comment, doc, or findings `source` field.

## Scope and diagnosis

- Suspected XY problem: ask for the underlying goal first.
- "Look deeper" means the prior pass treated symptoms. Find the root cause.
- Multi-file edit: list files and edits, then proceed.
- Ask first before adding a directory or > 2 abstraction layers.

## Code

- Make the smallest diff: no drive-by reformatting, renaming, reordering, helper extraction, or added error handling. If work outgrows the task, stop and suggest the rest.
- Parse, don't validate: typed wrappers at new module/API boundaries. Validate at boundaries, trust internal callers.
- Handle in-scope edge cases. Compile and pass tests before finishing.
- Follow the language's idioms and the codebase's conventions.
- No shortcuts, dead code, or stubs (`pass`, mocked logic, unfinished `TODO`).
- Use realistic names (no `foo`, `bar`, `temp`, `data`).
- Separate commands from queries, except atomics and fluent APIs.
- Prefer stdlib over a new dependency unless savings are large.
- Comments: fewest words, above the block, saying *why* (rule, constraint, rejected alternative). Note omitted code. `TODO` only for intentional deferred nuance.

## Git

- Default commit format: conventional title < 50 chars, body wrapped at 72, explaining trade-offs the diff hides. One plan step per commit.
- `diff.mnemonicPrefix` is on: diffs show `i/ w/ c/`, not `a/ b/`.
- Use `git mv` for tracked files.
- Subagents share the git index unless in separate worktrees. Before committing, verify `git diff --cached --stat` shows only your changes (`git commit -- <paths>` for whole files).
- Create worktrees with `git worktree add` in `$HOME/src/work/worktrees/swarm/<repo>/<name>`, never with the Agent tool's `isolation: "worktree"`.

## Shell and harness

- Use `rg` (never `grep`), `perl` for one-liners, `sed` only for partial reads, never `awk`, `python3` for one-off scripts, `jq` for JSON.
- Temp files go in the repo's `tmp/`, not `/tmp`.
- A hook block is a hard stop, for subagents too. Never bypass it via encoding, alternate tools, variables, or scripts. Report the block and its message.
- Editing `~/.claude` hooks or agents affects the live session. Run `shellcheck` and test with sample input first.
- Omit `name` on agents you wait on mid-turn (incl. superlite swarm `fresh`): named teammates reply only after turn end, deadlocking Poll. Use SendMessage by agent ID.
- Wait on background tasks with Poll/Monitor. Read `.output` or reports once, after exit, and keep them in a variable.
- Return `preview()` or `jq` slices, never whole outputs.
