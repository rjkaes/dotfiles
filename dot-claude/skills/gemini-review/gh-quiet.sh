# shellcheck shell=bash
# Sourced by the review skills' scripts. gh 2.106 prints an 8-line
# "hint: ... gh event listen" block on stderr after PR commands; the Bash
# tool shows stderr, so each call put those lines in the model's context.
# This gh drops hint blocks and passes every other stderr line, the exit
# code, stdin and stdout unchanged. No gh setting turns the hint off
# (gh help environment, 2.106.0).
gh() {
  local err rc=0
  # stdout goes straight out on fd 3; only stderr is captured.
  { err=$(command gh "$@" 2>&1 >&3 3>&-) || rc=$?; } 3>&1
  if [[ -n $err ]]; then
    # A hint block is its "hint:" line and the indented lines after it.
    perl -ne 'if (/^hint: /) { $hint = 1; next } $hint = 0 unless /^\s/; print unless $hint' <<<"$err" >&2
  fi
  return "$rc"
}
