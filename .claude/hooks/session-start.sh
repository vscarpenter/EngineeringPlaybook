#!/bin/sh
# SessionStart (compact|resume|startup): restore repository lessons, list
# active per-task notes files, and show recent commit context.

[ -n "$CLAUDE_PROJECT_DIR" ] && CDPATH= cd -- "$CLAUDE_PROJECT_DIR" 2>/dev/null || exit 0

if [ -f tasks/lessons.md ]; then
  echo '## tasks/lessons.md'
  cat tasks/lessons.md
fi

for f in tasks/*/todo.md; do
  [ -f "$f" ] && printf 'Task notes: %s\n' "$f"
done

git log --oneline -5 2>/dev/null
exit 0
