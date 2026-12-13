#!/bin/sh
# Example PreToolUse (Bash) secret-scanning hook for git commits.
# Uses a locally installed `gitleaks` binary (v8.19+) with `--redact` so raw
# matched secrets never enter stderr or agent context. Skips silently when
# gitleaks is absent and never downloads tools.
# Limits: matches `*git*commit*` broadly and scans `$CLAUDE_PROJECT_DIR` (not
# custom `git -C` targets). Pair with CI secret scanning.

command -v jq >/dev/null 2>&1 || exit 0
command -v gitleaks >/dev/null 2>&1 || exit 0

cmd=$(jq -ers 'if length == 1 then .[0].tool_input.command else null end | select(type == "string" and test("[^[:space:]]") and (contains("\u0000") | not))' 2>/dev/null) || exit 0

case "$cmd" in
  *git*commit*) ;;
  *) exit 0 ;;
esac

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && CDPATH= cd -- "$p" 2>/dev/null || exit 0

out=$(gitleaks git --pre-commit --staged --redact --no-banner 2>&1) || {
  printf '%s\n' "$out" | tail -n 30 >&2
  echo 'Blocked: gitleaks detected potential secrets in staged changes (AGENTS.md, Protected actions).' >&2
  exit 2
}
exit 0
