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

[ -r .claude/hooks/diagnostics.inc ] || {
  echo 'Check unavailable. Restore .claude/hooks/diagnostics.inc and report pending.' >&2
  exit 2
}
. ./.claude/hooks/diagnostics.inc

set --
if [ "${PLAYBOOK_OFFLINE:-0}" = 1 ]; then
  set -- --frozen
fi
playbook_check 'cargo test failed or prerequisites are unavailable.' cargo test "$@"
exit 0
