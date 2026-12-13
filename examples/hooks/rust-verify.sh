#!/bin/sh
# Example Stop hook for Rust projects (cargo test).
# Copy into .claude/hooks/ and invoke from .claude/settings.json Stop event.

command -v jq >/dev/null 2>&1 || exit 0
if [ "$(jq -r '.stop_hook_active // false' 2>/dev/null)" = 'true' ]; then
  exit 0
fi

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && CDPATH= cd -- "$p" 2>/dev/null || exit 0
[ -f Cargo.toml ] && command -v cargo >/dev/null 2>&1 || exit 0

out=$(cargo test 2>&1) || {
  printf '%s\n' "$out" | tail -n 30 >&2
  echo 'cargo test failed. Fix it before ending the session (AGENTS.md, Verification and review).' >&2
  exit 2
}

exit 0
