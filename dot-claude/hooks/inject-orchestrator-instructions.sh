#!/usr/bin/env bash
set -euo pipefail
input=$(cat)

# Subagent calls have agent_id set — silent pass so the directive
# only reaches the top-level orchestrator, not dispatched subagents.
if [[ "$(jq -r '.agent_id // empty' <<<"$input")" != "" ]]; then
  exit 0
fi

# New prompt starts a fresh delegation window: clear the multi-edit counter
# that enforce-subagent.sh advises from.
if [[ "${1:-}" != "session" ]]; then
  session_id=$(jq -r '.session_id // "nosession"' <<<"$input")
  rm -f "${TMPDIR:-/tmp}/claude-delegate/$session_id".count "${TMPDIR:-/tmp}/claude-delegate/$session_id".notified
fi

# Manual escape hatch for sessions where the main agent legitimately
# needs to do direct implementation work (e.g., bootstrapping a new
# repo before any subagents exist).
if [[ -n "${ALLOW_MAIN_AGENT_WORK:-}" ]]; then
  exit 0
fi

# Full text once per context window (SessionStart fires on startup, clear,
# and compact); every prompt gets only a one-line reminder. Per-prompt copies
# of the full text accumulated in history, ~1.9k chars per turn.
if [[ "${1:-}" == "session" ]]; then
  event=SessionStart
  file="$HOME/.claude/orchestrator-instructions.md"
  # Fail loudly: a silent exit would drop the rules from the orchestrator.
  if [[ ! -r "$file" ]]; then
    echo "inject-orchestrator-instructions: cannot read $file" >&2
    exit 1
  fi
  directive=$(<"$file")
else
  event=UserPromptSubmit
  directive="Orchestrator: deliverables and discovery go to subagents; orchestration artifacts are yours. Replies: write bounds as ≤/≥ and ranges as [a, b); mark unconfirmed claims and where you looked. Both override the output style."
fi

jq -n \
  --arg ctx "$directive" \
  --arg event "$event" \
  '{
    hookSpecificOutput: {
      hookEventName: $event,
      additionalContext: $ctx
    }
  }'

exit 0
