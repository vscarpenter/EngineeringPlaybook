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

t=$(jq -rs '
  if length != 1 or (.[0] | type) != "object" then error("invalid manifest")
  elif (.[0] | has("scripts") | not) then empty
  elif (.[0].scripts | type) != "object" then error("invalid scripts")
  elif (.[0].scripts | has("test") | not) then empty
  elif (.[0].scripts.test | type) != "string" then error("invalid test")
  else .[0].scripts.test end
' package.json 2>/dev/null) || {
  echo 'package.json does not parse. Report pending if repair is outside scope.' >&2
  exit 2
}
case "$t" in
  ''|*'no test specified'*) exit 0 ;;
esac

[ -r .claude/hooks/diagnostics.inc ] || {
  echo 'Check unavailable. Restore .claude/hooks/diagnostics.inc and report pending.' >&2
  exit 2
}
. ./.claude/hooks/diagnostics.inc

playbook_check 'The test suite is failing.' npm test

tsc=node_modules/.bin/tsc
if [ -f tsconfig.json ] && [ -x "$tsc" ]; then
  playbook_check 'The type check is failing.' "$tsc" --noEmit
fi
exit 0
