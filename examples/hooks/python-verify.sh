#!/bin/sh
# Example Stop hook for Python projects (pytest + ruff + mypy).
# Copy into .claude/hooks/ and invoke from .claude/settings.json Stop event.
# Acts only on tools already installed; never downloads packages.

command -v jq >/dev/null 2>&1 || exit 0
if [ "$(jq -r '.stop_hook_active // false' 2>/dev/null)" = 'true' ]; then
  exit 0
fi

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && cd "$p" 2>/dev/null || exit 0
[ -f pyproject.toml ] || [ -f pytest.ini ] || [ -f setup.cfg ] || exit 0

fail() {
  if [ -n "${2:-}" ]; then
    printf '%s\n' "$2" | tail -n 30 >&2
  fi
  echo "$1 Fix it before ending the session (AGENTS.md, Git and task state)." >&2
  exit 2
}

if command -v pytest >/dev/null 2>&1; then
  out=$(pytest 2>&1) || fail 'pytest failed.' "$out"
fi

if command -v ruff >/dev/null 2>&1; then
  out=$(ruff check . 2>&1) || fail 'ruff check failed.' "$out"
fi

if command -v mypy >/dev/null 2>&1 && [ -f pyproject.toml ]; then
  out=$(mypy . 2>&1) || fail 'mypy failed.' "$out"
fi

exit 0
