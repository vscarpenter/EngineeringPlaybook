#!/bin/sh
# Stop hook: bounded verification reminder for npm + TypeScript projects.
# Exits 0 immediately if jq is missing or stop_hook_active is true to prevent
# continuation loops. Emits up to 30 lines of failure diagnostics on stderr.

command -v jq >/dev/null 2>&1 || exit 0

if [ "$(jq -r '.stop_hook_active // false' 2>/dev/null)" = 'true' ]; then
  exit 0
fi

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && CDPATH= cd -- "$p" 2>/dev/null || exit 0
[ -f package.json ] && command -v npm >/dev/null 2>&1 || exit 0

fail() {
  if [ -n "${2:-}" ]; then
    printf '%s\n' "$2" | tail -n 30 >&2
  fi
  echo "$1 Fix it before ending the session (AGENTS.md, Verification and review)." >&2
  exit 2
}

t=$(jq -r '.scripts.test // empty' package.json 2>/dev/null) || fail 'package.json does not parse.'
case "$t" in
  ''|*'no test specified'*) exit 0 ;;
esac

test_out=$(npm test 2>&1) || fail 'The test suite is failing.' "$test_out"

tsc=node_modules/.bin/tsc
if [ -f tsconfig.json ] && [ -x "$tsc" ]; then
  tsc_out=$("$tsc" --noEmit 2>&1) || fail 'The type check is failing.' "$tsc_out"
fi

exit 0
