## Workflow

- **Working notes** (`tmp/` in repo, resumable by a fresh session): record only what takes ≥2 tool calls to rediscover: decisions+why, rejected paths+why, open questions, command+result. Use `file:line` for single-Read/`rg` facts; omit narration and anything already in code, `git log`, or superlite.
- **Specs/plans**: load the `spec-format` skill when writing or reviewing.
- **Memory**: auto memory is off; update versioned docs in place and stage with the change. Preferences → `~/.claude/CLAUDE.md`; repo rules/gotchas → repo `CLAUDE.md`; decisions+why → `docs/decisions/`; specs/contracts → `docs/<area>.md` (indexed in repo `CLAUDE.md` with read trigger).
- **Communication**: ground claims in opened code, docs, or search results; trace real paths (env var names ≠ semantics) and mark unconfirmed items + where you looked. Write ranges as `[a, b)`, bounds as `≤`, conditions as `⇒`/`iff`, quantifiers as `∀`/`∃`, subsets as `⊆`; plain "or", "any", "between", "only" leave edges and scope open. This overrides plain-words rules in output styles. State findings on merit; never attribute to a reviewer or model in any repo/external artifact (commits, PRs, issues, review/code comments, docs, findings `source` field).
- **Scope & diagnosis**: suspect XY problem → ask underlying goal first. "Look deeper" → prior pass treated symptoms; find root cause. Multi-file edits → list files and edits, then proceed; ask first for new directories or >2 abstraction layers.

## Code & Git

- **Smallest diff**: no drive-by reformatting, renaming, reordering, helper extraction, or added error handling. If work outgrows the task, stop and suggest the rest.
- **Boundaries & quality**: "parse, don't validate" via typed wrappers at new module/API boundaries; validate at boundaries, trust internal callers. Handle in-scope edge cases; compile and pass tests before finishing.
- **Code hygiene**: idiomatic for the language and the codebase's conventions; no shortcuts, dead code, or stub placeholders (`pass`, mocked logic, unfinished `TODO`). Realistic names (no `foo`, `bar`, `temp`, `data`). CQS default (atomics, fluent APIs excepted). Stdlib over new deps unless savings are large.
- **Comments**: fewest words, above the block, explaining *why* (rule, constraint, rejected alternative). Note omitted code; `TODO` only for intentional deferred nuance.
- **Git & commits**: conventional title <50 chars, body wrapped at 72, explaining trade-offs the diff hides; one plan step per commit. `diff.mnemonicPrefix` is on (`i/ w/ c/`, not `a/ b/`). Use `git mv` for tracked files; `git -C <path>` (not `cd`) for other repos.
- **Staging & worktrees**: subagents share the git index unless in separate worktrees; verify `git diff --cached --stat` shows only your changes (`git commit -- <paths>` for whole files). Put worktrees in `$HOME/src/work/worktrees/swarm/<repo>/<name>` via `git worktree add`; never use the Agent tool's `isolation: "worktree"` default.

## Shell & Harness

- **CLI tools**: `rg` (never `grep`), `perl` for one-liners, `sed` only for partial reads (never `awk`), `python3` for one-off scripts, `jq` for JSON.
- **Temp files**: bash temp files go in `tmp/`, not `/tmp` (`tmp-path-guard` covers only Write/Edit).
- **Hook blocks**: hard stop (subagents too). Never bypass via encoding, alternate tools, variables, or scripts; report the block and message.
- **Live config**: editing `~/.claude` hooks/agents affects the live session; run `shellcheck` and test with sample input first.
- **Mid-turn agents**: omit `name` on agents you wait on mid-turn (incl. superlite swarm `fresh`); named teammates reply only after turn end, deadlocking Poll. Use SendMessage by agent ID.
- **Background tasks & outputs**: wait with Poll/Monitor; read `.output` or reports once after exit and keep in a variable (re-reading a growing `.output` resends it). Return `preview()` or `jq` slices, never whole outputs.
