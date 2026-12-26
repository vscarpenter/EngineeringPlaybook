#!/bin/sh
# Example PreToolUse (Bash) secret-scanning hook for git commits.
# Uses a locally installed `gitleaks` binary (v8.19+) with `--redact` so raw
# matched secrets never enter stderr or agent context. Skips silently when
# gitleaks is absent and never downloads tools.
# Parses command segments so benign strings like `echo "git commit"` or
# `git log --grep="git commit"` do not trigger a scan. Pair with CI scanning.

command -v jq >/dev/null 2>&1 || exit 0
command -v gitleaks >/dev/null 2>&1 || exit 0

# Emit "1" only if an unquoted shell segment actually invokes `git ... commit`.
is_git_commit=$(jq -ers '
  if length == 1 then .[0].tool_input.command else null end
  | select(type == "string" and test("[^[:space:]]") and (contains("\u0000") | not))
  | explode as $a
  | ($a | length) as $n
  | reduce range(0; $n) as $i (
      {segs: [], toks: [], cur: "", has: false, sq: false, dq: false, esc: false, cmt: false};
      ($a[$i]) as $c
      | if .cmt then
          if $c == 10 then
            .cmt = false
            | (if .has then .toks += [.cur] else . end)
            | .cur = "" | .has = false
            | (if (.toks | length) > 0 then .segs += [.toks] else . end)
            | .toks = []
          else . end
        elif .esc then
          if $c == 10 then .esc = false
          else .cur += ([$c] | implode) | .has = true | .esc = false end
        elif .sq then
          if $c == 39 then .sq = false else .cur += ([$c] | implode) | .has = true end
        elif .dq then
          if $c == 34 then .dq = false
          elif $c == 92 then .esc = true
          else .cur += ([$c] | implode) | .has = true end
        else
          if $c == 35 and (.has | not) then .cmt = true
          elif $c == 92 then .esc = true
          elif $c == 39 then .sq = true | .has = true
          elif $c == 34 then .dq = true | .has = true
          elif $c == 38 and (($i > 0 and ($a[$i - 1] == 62 or $a[$i - 1] == 60)) or (($i + 1) < $n and $a[$i + 1] == 62)) then
            .cur += "&" | .has = true
          elif ($c == 59 or $c == 124 or $c == 38 or $c == 10 or $c == 40 or $c == 41) then
            (if .has then .toks += [.cur] else . end)
            | .cur = "" | .has = false
            | (if (.toks | length) > 0 then .segs += [.toks] else . end)
            | .toks = []
          elif ($c == 32 or $c == 9 or $c == 13) then
            (if .has then .toks += [.cur] else . end)
            | .cur = "" | .has = false
          else .cur += ([$c] | implode) | .has = true end
        end
    )
  | (if .has then .toks += [.cur] else . end)
  | (if (.toks | length) > 0 then .segs += [.toks] else . end)
  | .segs
  | any(
      # Strip leading env assignments, redirections, group keywords, and simple wrappers.
      reduce .[] as $t (
        {mode: "cmd", skip: false, hit: false};
        if .hit then .
        elif .skip then .skip = false
        elif .mode == "cmd" then
          if ($t | test("^[A-Za-z_][A-Za-z0-9_]*=")) or ($t | test("^[0-9]*[<>]")) or ($t == "env") or ($t == "sudo") or ($t == "command") or ($t == "{") or ($t == "!") or ($t == "then") or ($t == "do") or ($t == "else") then .
          elif (($t | split("/") | last) == "git") then .mode = "git"
          else .mode = "done" end
        elif .mode == "git" then
          if ($t == "-C" or $t == "-c" or $t == "--git-dir" or $t == "--work-tree" or $t == "--namespace" or $t == "--super-prefix" or $t == "--config-env") then .skip = true
          elif ($t | startswith("-")) or ($t | test("^[0-9]*[<>]")) then .
          elif $t == "commit" then .hit = true | .mode = "done"
          else .mode = "done" end
        else . end
      ) | .hit
    )
  | if . then "1" else "0" end
' 2>/dev/null) || exit 0

[ "$is_git_commit" = "1" ] || exit 0

p="${CLAUDE_PROJECT_DIR%/}"
[ -n "$p" ] && CDPATH= cd -- "$p" 2>/dev/null || exit 0

[ -r .claude/hooks/diagnostics.inc ] || {
  echo 'Check unavailable. Restore .claude/hooks/diagnostics.inc and report pending.' >&2
  exit 2
}
. ./.claude/hooks/diagnostics.inc

playbook_capture gitleaks git --pre-commit --staged --redact --no-banner || {
  playbook_report
  echo 'Blocked: scan failed or flagged staged changes (AGENTS.md, Protected actions).' >&2
  exit 2
}
exit 0
