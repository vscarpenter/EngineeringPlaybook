#!/bin/sh
# PostToolUse (Edit|Write): format the written file with the project-installed
# Biome binary when present. Checks physical project containment and skips
# file symlinks and node_modules. Never downloads a missing tool.

command -v jq >/dev/null 2>&1 || exit 0

# Append a "/" sentinel so command substitution preserves trailing newlines.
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

b=node_modules/.bin/biome
[ -x "$b" ] && "$b" format --write "$f" >/dev/null 2>&1
exit 0
