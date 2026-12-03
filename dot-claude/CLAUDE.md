## Preferences

- **Always** use superlite: it is the session's plan task list, tracking progress and the steps still required.
- **Always** try decomposing tasks into parallel builds using superlite swarm; each build is its own smallest diff. Parallelism splits the work; it never widens a build's scope.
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
- Auto memory off. Knowledge lives in versioned docs, rewritten in place, staged with the change. Preferences → `~/.claude/CLAUDE.md`; repo conventions/gotchas → its `CLAUDE.md`; decisions+why → `docs/decisions/`; specs/contracts → `docs/<area>.md`, listed in repo `CLAUDE.md` with read condition.

## Specs and plans

Writing or reviewing a spec or plan: load the `spec-format` skill (review-section order, 100-line budget, implementation appendix).

## Agent routing policy

| Work | Agent |
|-|-|
| Plan-driven feature | `feature-engineer` |
| .NET feature | `dotnet-contribution:dotnet-architect` |
| Zero-behavior-change refactor | `refactor-engineer` |
| Legacy modernization | `code-refactoring:code-refactoring-legacy-modernizer` |
| Schemas, migrations, queries, SQL-heavy | `database-architect` |
| ADRs, API docs, runbooks, READMEs, inline docs | `technical-writer` |
| Debugging | `debugging-toolkit:debugging-toolkit-debugger` |
| Test suites | `backend-development:backend-development-test-automator` |
| Security review | `backend-development:backend-development-security-auditor` |
| Audit vs spec | `spec-reviewer` |
| Adversarial second opinion from Gemini | `gemini-consultant` |

Dispatch contract (Goal, Context, Escalate, Validation, Non-goals), model policy and agent sizing: `hooks/inject-delegate-directive.sh`, injected at session start; `hooks/agent-input-guard` enforces it.
