#!/bin/sh
# Example Stop hook for Python projects (pytest, ruff, and optional mypy).
# Prefers .venv/bin/<tool> when executable; falls back to PATH.
# Acts only on tools already installed; never downloads packages.

command -v jq >/dev/null 2>&1 || exit 0
if [ "$(jq -r '.stop_hook_active // false' 2>/dev/null)" = 'true' ]; then
  exit 0
fi

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && CDPATH= cd -- "$p" 2>/dev/null || exit 0
[ -f pyproject.toml ] || [ -f pytest.ini ] || [ -f setup.cfg ] || [ -f mypy.ini ] || [ -f .mypy.ini ] || exit 0

fail() {
  if [ -n "${2:-}" ]; then
    printf '%s\n' "$2" | tail -n 30 >&2
  fi
  echo "$1 Fix it before ending the session (AGENTS.md, Verification and review)." >&2
  exit 2
}

pick_tool() {
  if [ -x ".venv/bin/$1" ]; then
    printf '%s\n' ".venv/bin/$1"
  elif command -v "$1" >/dev/null 2>&1; then
    printf '%s\n' "$1"
  fi
}

pytest_bin=$(pick_tool pytest)
if [ -n "$pytest_bin" ]; then
  out=$("$pytest_bin" 2>&1) || fail 'pytest failed.' "$out"
fi

ruff_bin=$(pick_tool ruff)
if [ -n "$ruff_bin" ]; then
  out=$("$ruff_bin" check . 2>&1) || fail 'ruff check failed.' "$out"
fi

mypy_bin=$(pick_tool mypy)
if [ -n "$mypy_bin" ]; then
  if [ -f mypy.ini ] || [ -f .mypy.ini ] || grep -q '\[tool\.mypy\]' pyproject.toml 2>/dev/null || grep -q '\[mypy\]' setup.cfg 2>/dev/null; then
    out=$("$mypy_bin" . 2>&1) || fail 'mypy failed.' "$out"
  fi
fi

exit 0
