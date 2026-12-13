#!/bin/sh
# PreToolUse (Bash) guard: best-effort protection against common destructive
# commands, check bypasses, and direct commits to main/master.
# Harness permissions and OS sandboxing remain the security boundary.

block() {
  echo "Blocked: $1 Ask a human for explicit confirmation (AGENTS.md, Protected actions)." >&2
  exit 2
}

command -v jq >/dev/null 2>&1 || block 'jq is required to check commands.'
command -v grep >/dev/null 2>&1 || block 'grep is required to check commands.'

matches() {
  printf '%s\n' "$1" | grep -Eiq "$2"
  guard_status=$?
  case "$guard_status" in
    0) return 0 ;;
    1) return 1 ;;
    *) block 'The command matcher failed.' ;;
  esac
}

# Validate the payload strictly (single JSON object, non-empty string, no NUL)
# and tokenize it into shell command segments separated by unquoted operators
# (;, &&, ||, |, &, newline). Output is one TSV line per segment.
guard_segments=$(jq -ers '
  if length == 1 then .[0].tool_input.command else null end
  | select(type == "string" and test("[^[:space:]]") and (contains("\u0000") | not))
  | explode
  | reduce .[] as $c (
      {segs: [], toks: [], cur: "", has: false, sq: false, dq: false, esc: false};
      if .esc then
        .cur += (if $c == 10 then " " else ([$c] | implode) end) | .has = true | .esc = false
      elif .sq then
        if $c == 39 then .sq = false
        else .cur += (if $c == 10 then " " else ([$c] | implode) end) | .has = true
        end
      elif .dq then
        if $c == 34 then .dq = false
        elif $c == 92 then .esc = true
        else .cur += (if $c == 10 then " " else ([$c] | implode) end) | .has = true
        end
      else
        if $c == 92 then .esc = true
        elif $c == 39 then .sq = true | .has = true
        elif $c == 34 then .dq = true | .has = true
        elif ($c == 59 or $c == 124 or $c == 38 or $c == 10) then
          (if .has then .toks += [.cur] else . end)
          | .cur = "" | .has = false
          | (if (.toks | length) > 0 then .segs += [.toks] else . end)
          | .toks = []
        elif ($c == 32 or $c == 9 or $c == 13) then
          (if .has then .toks += [.cur] else . end)
          | .cur = "" | .has = false
        else
          .cur += ([$c] | implode) | .has = true
        end
      end
    )
  | (if .has then .toks += [.cur] else . end)
  | (if (.toks | length) > 0 then .segs += [.toks] else . end)
  | .segs[]
  | map(gsub("[\t\r\n]+"; " "))
  | @tsv
' 2>/dev/null) || block 'Invalid Bash hook input.'

[ -n "$guard_segments" ] || block 'Invalid Bash hook input.'

# Run grep once on the validated command so a broken grep fails closed even on
# benign commands (matches should_fail_closed_when_the_command_matcher_errors).
matches "$guard_segments" '^__never_matches_guard_probe__$' && true

guard_is_git_opt_with_arg() {
  case "$1" in
    -C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--config-env) return 0 ;;
    *) return 1 ;;
  esac
}

guard_check_git() {
  guard_repo="${CLAUDE_PROJECT_DIR:-.}"
  guard_sub=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -C)
        shift
        [ $# -gt 0 ] && guard_repo="$1"
        ;;
      -C?*)
        guard_repo="${1#-C}"
        ;;
      --git-dir=*|--work-tree=*|--namespace=*|--super-prefix=*|--config-env=*)
        ;;
      -*)
        if guard_is_git_opt_with_arg "$1"; then
          shift
        fi
        ;;
      *)
        guard_sub="$1"
        shift
        break
        ;;
    esac
    [ $# -gt 0 ] && shift
  done

  case "$guard_sub" in
    push)
      while [ $# -gt 0 ]; do
        case "$1" in
          --force|--force=*|--force-with-lease|--force-with-lease=*|--force-if-includes|--delete|--mirror|--no-verify)
            block 'Destructive git push or hook bypass.'
            ;;
          --*)
            ;;
          -*)
            if matches "$1" '^-[[:alpha:]]*[fd][[:alpha:]]*$'; then
              block 'Destructive git push.'
            fi
            ;;
          +*|:*)
            block 'Destructive git push refspec.'
            ;;
        esac
        shift
      done
      ;;
    branch)
      while [ $# -gt 0 ]; do
        case "$1" in
          --delete|--force)
            block 'Destructive git branch operation.'
            ;;
          --*)
            ;;
          -M|-[!-]*M*)
            block 'Destructive git branch force-move (-M).'
            ;;
          -*)
            if matches "$1" '^-[[:alpha:]]*[df][[:alpha:]]*$'; then
              block 'Destructive git branch operation.'
            fi
            ;;
        esac
        shift
      done
      ;;
    tag)
      while [ $# -gt 0 ]; do
        case "$1" in
          --delete|-d)
            block 'Destructive git tag deletion.'
            ;;
          -*)
            if matches "$1" '^-[[:alpha:]]*d[[:alpha:]]*$'; then
              block 'Destructive git tag deletion.'
            fi
            ;;
        esac
        shift
      done
      ;;
    reset)
      while [ $# -gt 0 ]; do
        case "$1" in
          --hard) block 'Destructive git reset --hard.' ;;
        esac
        shift
      done
      ;;
    clean)
      while [ $# -gt 0 ]; do
        case "$1" in
          --force) block 'Destructive git clean.' ;;
          --*) ;;
          -*)
            if matches "$1" '^-[[:alpha:]]*f[[:alpha:]]*$'; then
              block 'Destructive git clean.'
            fi
            ;;
        esac
        shift
      done
      ;;
    checkout)
      guard_seen_sep=0
      while [ $# -gt 0 ]; do
        case "$1" in
          --) guard_seen_sep=1 ;;
          .|./)
            if [ "$guard_seen_sep" -eq 1 ] || [ $# -eq 1 ]; then
              block 'Destructive git checkout of working tree.'
            fi
            ;;
        esac
        shift
      done
      ;;
    restore)
      guard_staged_only=0
      guard_worktree=0
      guard_has_dot=0
      while [ $# -gt 0 ]; do
        case "$1" in
          -S|--staged) guard_staged_only=1 ;;
          -W|--worktree) guard_worktree=1 ;;
          .|./) guard_has_dot=1 ;;
        esac
        shift
      done
      if [ "$guard_has_dot" -eq 1 ] && { [ "$guard_staged_only" -eq 0 ] || [ "$guard_worktree" -eq 1 ]; }; then
        block 'Destructive git restore of working tree.'
      fi
      ;;
    commit)
      while [ $# -gt 0 ]; do
        case "$1" in
          -m|-F|-C|-c|--message|--file|--author|--date|--trailer)
            shift
            ;;
          --no-verify|-n)
            block 'Bypassing commit hooks with --no-verify is prohibited.'
            ;;
          --*)
            ;;
          -*)
            if matches "$1" '^-[[:alpha:]]*n[[:alpha:]]*$'; then
              block 'Bypassing commit hooks with -n/--no-verify is prohibited.'
            fi
            if matches "$1" '^-[[:alpha:]]*m$'; then
              shift
            fi
            ;;
        esac
        [ $# -gt 0 ] && shift
      done
      if [ -n "$guard_repo" ] && [ -d "$guard_repo" ] && command -v git >/dev/null 2>&1; then
        guard_branch=$(git -C "$guard_repo" symbolic-ref --short HEAD 2>/dev/null || true)
        case "$guard_branch" in
          main|master)
            block "Direct commit to protected branch ($guard_branch)."
            ;;
        esac
      fi
      ;;
  esac
}

guard_check_rm() {
  guard_rec=0
  guard_danger=0
  guard_end_opts=0
  while [ $# -gt 0 ]; do
    if [ "$guard_end_opts" -eq 0 ]; then
      case "$1" in
        --)
          guard_end_opts=1
          shift
          continue
          ;;
        --recursive)
          guard_rec=1
          shift
          continue
          ;;
        --*)
          shift
          continue
          ;;
        -*)
          if matches "$1" '^-[[:alpha:]]*r[[:alpha:]]*$'; then
            guard_rec=1
          fi
          shift
          continue
          ;;
      esac
    fi
    if matches "$1" '^(/+[*]?|~/?[*]?|\$HOME/?[*]?|\$\{HOME\}/?[*]?|\.{1,2}/?[*]?)$'; then
      guard_danger=1
    fi
    shift
  done
  if [ "$guard_rec" -eq 1 ] && [ "$guard_danger" -eq 1 ]; then
    block 'Recursive deletion of root, home, or workspace root.'
  fi
}

guard_check_segment() {
  # Strip leading KEY=VALUE environment assignments and wrapper commands.
  while [ $# -gt 0 ]; do
    case "$1" in
      *=*)
        if matches "$1" '^[A-Za-z_][A-Za-z0-9_]*='; then
          shift
          continue
        fi
        ;;
      command|env|sudo)
        shift
        continue
        ;;
    esac
    break
  done
  [ $# -gt 0 ] || return 0

  guard_cmd="${1##*/}"
  shift

  case "$guard_cmd" in
    git)
      guard_check_git "$@"
      ;;
    rm)
      guard_check_rm "$@"
      ;;
    grep|egrep|fgrep|rg|ag|ack|echo|printf)
      # Read-only search or text output: do not match SQL words inside arguments.
      ;;
    *)
      guard_joined="$guard_cmd $*"
      if matches "$guard_joined" '(^|[^[:alnum:]_])drop[[:space:]]+(table|database)([[:space:];]|$)'; then
        block 'Destructive SQL DROP command.'
      fi
      ;;
  esac
}

guard_nl='
'
guard_tab=$(printf '\t')
guard_rest="$guard_segments"
while [ -n "$guard_rest" ]; do
  case "$guard_rest" in
    *"$guard_nl"*)
      guard_line="${guard_rest%%"$guard_nl"*}"
      guard_rest="${guard_rest#*"$guard_nl"}"
      ;;
    *)
      guard_line="$guard_rest"
      guard_rest=""
      ;;
  esac
  [ -n "$guard_line" ] || continue
  guard_old_ifs="$IFS"
  IFS="$guard_tab"
  set -f
  # shellcheck disable=SC2086
  set -- $guard_line
  set +f
  IFS="$guard_old_ifs"
  guard_check_segment "$@"
done

exit 0
