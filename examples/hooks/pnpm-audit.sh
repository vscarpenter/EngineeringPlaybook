#!/bin/sh
# Example PostToolUse (Edit|Write) hook for pnpm repositories.
# Runs `pnpm audit --audit-level=high` only when package.json or pnpm-lock.yaml
# inside the project changes and both pnpm and pnpm-lock.yaml are present.
# For Yarn Classic/Berry, replace `pnpm-lock.yaml` with `yarn.lock` and adapt
# the audit command to `yarn npm audit --severity high` (Berry) or
# `yarn audit --level high` (Classic).

command -v jq >/dev/null 2>&1 || exit 0

f=$(jq -ers 'if length == 1 then .[0].tool_input.file_path else null end | select(type == "string" and length > 0 and (contains("\u0000") | not)) | . + "/"' 2>/dev/null) || exit 0
f=${f%/}

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && CDPATH= cd -P -- "$p" 2>/dev/null || exit 0
p=$(pwd -P && printf /) || exit 0
p=${p%?/}

case "$f" in /*) ;; *) exit 0 ;; esac
case "$f" in */../*|*/..|*/node_modules/*) exit 0 ;; esac
[ ! -L "$f" ] && [ -f "$f" ] || exit 0

d=$(CDPATH= cd -P -- "${f%/*}" 2>/dev/null && pwd -P && printf /) || exit 0
d=${d%?/}
case "$d/" in "$p/"*) ;; *) exit 0 ;; esac

f="$d/${f##*/}"
case "$f" in */node_modules/*) exit 0 ;; esac

case "${f##*/}" in
  package.json|pnpm-lock.yaml) ;;
  *) exit 0 ;;
esac

[ -f pnpm-lock.yaml ] && command -v pnpm >/dev/null 2>&1 || exit 0

pnpm audit --audit-level=high >&2 || {
  echo 'pnpm audit failed or found issues. Resolve them before continuing.' >&2
  exit 2
}
exit 0
