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

matches_cs() {
  printf '%s\n' "$1" | grep -Eq "$2"
  guard_status=$?
  case "$guard_status" in
    0) return 0 ;;
    1) return 1 ;;
    *) block 'The command matcher failed.' ;;
  esac
}

# Validate the payload strictly (single JSON object, non-empty string, no NUL)
# and tokenize it into shell command segments separated by unquoted operators
# (;, &&, ||, |, &, newline) while honoring unquoted # comments.
#
# Output format:
#   Line 1: "__OK__" (distinguishes comment-only valid input from invalid JSON)
#   Lines 2+: "<piped>\037<tok1>\037<tok2>..." where <piped> is 1 if piped via
#   single "|" into a downstream command (else 0), and each token starts with
#   "Q" (contained quotes) or "U" (unquoted) so POSIX IFS never collapses or
#   drops empty quoted arguments such as -m "" or -C "".
guard_parsed=$(jq -ers '
  if length == 1 then .[0].tool_input.command else null end
  | select(type == "string" and test("[^[:space:]]") and (contains("\u0000") | not))
  | explode
  | reduce .[] as $c (
      {segs: [], toks: [], cur: "", has: false, quoted: false,
       sq: false, dq: false, esc: false, cmt: false, pipe_pend: false};
      if .cmt then
        if $c == 10 then
          .cmt = false
          | (if .has then .toks += [(if .quoted then "Q" else "U" end) + .cur] else . end)
          | .cur = "" | .has = false | .quoted = false
          | (if (.toks | length) > 0 then .segs += [{piped: 0, toks: .toks}] else . end)
          | .toks = []
        else .
        end
      elif .esc then
        .cur += (if $c == 10 then " " else ([$c] | implode) end)
        | .has = true | .esc = false | .pipe_pend = false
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
        if .pipe_pend and $c == 124 then
          # Second "|" makes "||" (logical OR), not a pipe.
          .segs[-1].piped = 0 | .pipe_pend = false
        elif $c == 124 then
          (if .has then .toks += [(if .quoted then "Q" else "U" end) + .cur] else . end)
          | .cur = "" | .has = false | .quoted = false
          | (if (.toks | length) > 0 then .segs += [{piped: 1, toks: .toks}] | .pipe_pend = true else .pipe_pend = false end)
          | .toks = []
        else
          .pipe_pend = false
          | if $c == 35 and (.has | not) then
              .cmt = true
            elif $c == 92 then
              .esc = true
            elif $c == 39 then
              .sq = true | .has = true | .quoted = true
            elif $c == 34 then
              .dq = true | .has = true | .quoted = true
            elif ($c == 59 or $c == 38 or $c == 10) then
              (if .has then .toks += [(if .quoted then "Q" else "U" end) + .cur] else . end)
              | .cur = "" | .has = false | .quoted = false
              | (if (.toks | length) > 0 then .segs += [{piped: 0, toks: .toks}] else . end)
              | .toks = []
            elif ($c == 32 or $c == 9 or $c == 13) then
              (if .has then .toks += [(if .quoted then "Q" else "U" end) + .cur] else . end)
              | .cur = "" | .has = false | .quoted = false
            else
              .cur += ([$c] | implode) | .has = true
            end
        end
      end
    )
  | (if .has then .toks += [(if .quoted then "Q" else "U" end) + .cur] else . end)
  | (if (.toks | length) > 0 then .segs += [{piped: 0, toks: .toks}] else . end)
  | "__OK__",
    (.segs[] | ([(.piped | tostring)] + (.toks | map(gsub("[\u001f\r\n]+"; " ")))) | join("\u001f"))
' 2>/dev/null) || block 'Invalid Bash hook input.'

case "$guard_parsed" in
  __OK__*) ;;
  *) block 'Invalid Bash hook input.' ;;
esac

# Run grep once on the validated command so a broken grep fails closed even on
# benign commands (matches should_fail_closed_when_the_command_matcher_errors).
matches "$guard_parsed" '^__never_matches_guard_probe__$' && true

guard_is_git_opt_with_arg() {
  case "$1" in
    -C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--config-env) return 0 ;;
    *) return 1 ;;
  esac
}

guard_compose_repo() {
  [ -n "$1" ] || return 0
  case "$1" in
    /*) guard_repo="$1" ;;
    *)
      if [ -n "$guard_repo" ]; then
        guard_repo="${guard_repo%/}/$1"
      else
        guard_repo="$1"
      fi
      ;;
  esac
}

# Inspect a short-option cluster (without leading "-") char-by-char.
# Args: <cluster> <quoted_flag:Q|U> <danger_chars> <arg_taking_chars>
# Returns 0 if a danger flag is found, 2 if the last char takes a separate
# next argument, 1 otherwise.
guard_scan_short_cluster() {
  gsc_rest="$1"
  gsc_q="$2"
  gsc_danger="$3"
  gsc_takes="$4"
  while [ -n "$gsc_rest" ]; do
    gsc_ch=$(printf '%s' "$gsc_rest" | awk '{print substr($0, 1, 1)}')
    gsc_rest="${gsc_rest#?}"
    case "$gsc_danger" in
      *"$gsc_ch"*) return 0 ;;
    esac
    case "$gsc_takes" in
      *"$gsc_ch"*)
        # If value is already attached (non-empty rest or quoted empty suffix
        # like -m""), stop scanning without consuming the next argument.
        if [ -n "$gsc_rest" ] || [ "$gsc_q" = "Q" ]; then
          return 1
        fi
        return 2
        ;;
    esac
  done
  return 1
}

guard_check_git() {
  guard_repo="${CLAUDE_PROJECT_DIR:-.}"
  guard_sub=""
  guard_hooks_override=0

  while [ $# -gt 0 ]; do
    guard_q="${1%"${1#?}"}"
    guard_val="${1#?}"
    case "$guard_val" in
      -C)
        if [ "$guard_q" = "U" ] && [ $# -gt 1 ]; then
          shift
          guard_compose_repo "${1#?}"
        fi
        ;;
      -C?*)
        guard_compose_repo "${guard_val#-C}"
        ;;
      -c)
        if [ "$guard_q" = "U" ] && [ $# -gt 1 ]; then
          shift
          if matches "${1#?}" '^core\.hookspath='; then
            guard_hooks_override=1
          fi
        fi
        ;;
      -c?*)
        if matches "${guard_val#-c}" '^core\.hookspath='; then
          guard_hooks_override=1
        fi
        ;;
      --git-dir=*|--work-tree=*|--namespace=*|--super-prefix=*|--config-env=*)
        ;;
      -*)
        if [ "$guard_q" = "U" ] && guard_is_git_opt_with_arg "$guard_val"; then
          [ $# -gt 1 ] && shift
        fi
        ;;
      *)
        guard_sub="$guard_val"
        shift
        break
        ;;
    esac
    [ $# -gt 0 ] && shift
  done

  guard_end_opts=0
  case "$guard_sub" in
    push)
      [ "$guard_hooks_override" -eq 1 ] && block 'Overriding core.hooksPath on git push is prohibited.'
      while [ $# -gt 0 ]; do
        guard_q="${1%"${1#?}"}"
        guard_val="${1#?}"
        if [ "$guard_end_opts" -eq 0 ]; then
          case "$guard_val" in
            --)
              guard_end_opts=1
              shift
              continue
              ;;
            --force|--force=*|--force-with-lease|--force-with-lease=*|--force-if-includes|--delete|--mirror|--no-verify)
              block 'Destructive git push or hook bypass.'
              ;;
            --push-option|--receive-pack|--exec|--repo)
              [ "$guard_q" = "U" ] && [ $# -gt 1 ] && shift
              shift
              continue
              ;;
            --*)
              shift
              continue
              ;;
            -?*)
              guard_scan_short_cluster "${guard_val#-}" "$guard_q" "fd" "o"
              case $? in
                0) block 'Destructive git push.' ;;
                2) [ $# -gt 1 ] && shift ;;
              esac
              shift
              continue
              ;;
          esac
        fi
        case "$guard_val" in
          +*|:*) block 'Destructive git push refspec.' ;;
        esac
        shift
      done
      ;;
    branch)
      while [ $# -gt 0 ]; do
        guard_q="${1%"${1#?}"}"
        guard_val="${1#?}"
        if [ "$guard_end_opts" -eq 0 ]; then
          case "$guard_val" in
            --)
              guard_end_opts=1
              shift
              continue
              ;;
            --delete|--force)
              block 'Destructive git branch operation.'
              ;;
            --*)
              shift
              continue
              ;;
            -?*)
              guard_scan_short_cluster "${guard_val#-}" "$guard_q" "dDfM" "mcCu"
              case $? in
                0) block 'Destructive git branch operation.' ;;
                2) ;;
              esac
              shift
              continue
              ;;
          esac
        fi
        shift
      done
      ;;
    tag)
      while [ $# -gt 0 ]; do
        guard_q="${1%"${1#?}"}"
        guard_val="${1#?}"
        if [ "$guard_end_opts" -eq 0 ]; then
          case "$guard_val" in
            --)
              guard_end_opts=1
              shift
              continue
              ;;
            --delete)
              block 'Destructive git tag deletion.'
              ;;
            --message|--file|--local-user|--cleanup|--points-at|--merged|--no-merged|--contains|--no-contains|--sort|--format)
              [ "$guard_q" = "U" ] && [ $# -gt 1 ] && shift
              shift
              continue
              ;;
            --*)
              shift
              continue
              ;;
            -?*)
              guard_scan_short_cluster "${guard_val#-}" "$guard_q" "d" "mFu"
              case $? in
                0) block 'Destructive git tag deletion.' ;;
                2) [ $# -gt 1 ] && shift ;;
              esac
              shift
              continue
              ;;
          esac
        fi
        shift
      done
      ;;
    reset)
      while [ $# -gt 0 ]; do
        guard_val="${1#?}"
        case "$guard_val" in
          --) break ;;
          --hard) block 'Destructive git reset --hard.' ;;
        esac
        shift
      done
      ;;
    clean)
      while [ $# -gt 0 ]; do
        guard_q="${1%"${1#?}"}"
        guard_val="${1#?}"
        case "$guard_val" in
          --) break ;;
          --force) block 'Destructive git clean.' ;;
          --exclude)
            [ "$guard_q" = "U" ] && [ $# -gt 1 ] && shift
            ;;
          --*) ;;
          -?*)
            guard_scan_short_cluster "${guard_val#-}" "$guard_q" "f" "e"
            case $? in
              0) block 'Destructive git clean.' ;;
              2) [ $# -gt 1 ] && shift ;;
            esac
            ;;
        esac
        shift
      done
      ;;
    checkout)
      while [ $# -gt 0 ]; do
        guard_q="${1%"${1#?}"}"
        guard_val="${1#?}"
        if [ "$guard_end_opts" -eq 0 ]; then
          case "$guard_val" in
            --)
              guard_end_opts=1
              shift
              continue
              ;;
            --force)
              block 'Destructive git checkout --force.'
              ;;
            -b|-B|--orphan|--conflict|--pathspec-from-file)
              [ "$guard_q" = "U" ] && [ $# -gt 1 ] && shift
              shift
              continue
              ;;
            --*)
              shift
              continue
              ;;
            -?*)
              guard_scan_short_cluster "${guard_val#-}" "$guard_q" "f" "bB"
              case $? in
                0) block 'Destructive git checkout -f.' ;;
                2) [ $# -gt 1 ] && shift ;;
              esac
              shift
              continue
              ;;
          esac
        fi
        case "$guard_val" in
          .|./|:/) block 'Destructive git checkout of working tree.' ;;
        esac
        shift
      done
      ;;
    restore)
      guard_staged_only=0
      guard_worktree=0
      guard_has_dot=0
      while [ $# -gt 0 ]; do
        guard_val="${1#?}"
        if [ "$guard_end_opts" -eq 0 ]; then
          case "$guard_val" in
            --)
              guard_end_opts=1
              shift
              continue
              ;;
            -S|--staged)
              guard_staged_only=1
              shift
              continue
              ;;
            -W|--worktree)
              guard_worktree=1
              shift
              continue
              ;;
            -s|--source)
              [ $# -gt 1 ] && shift
              shift
              continue
              ;;
            -*)
              shift
              continue
              ;;
          esac
        fi
        case "$guard_val" in
          .|./|:/) guard_has_dot=1 ;;
        esac
        shift
      done
      if [ "$guard_has_dot" -eq 1 ] && { [ "$guard_staged_only" -eq 0 ] || [ "$guard_worktree" -eq 1 ]; }; then
        block 'Destructive git restore of working tree.'
      fi
      ;;
    commit)
      [ "$guard_hooks_override" -eq 1 ] && block 'Overriding core.hooksPath on git commit is prohibited.'
      while [ $# -gt 0 ]; do
        guard_q="${1%"${1#?}"}"
        guard_val="${1#?}"
        if [ "$guard_end_opts" -eq 0 ]; then
          case "$guard_val" in
            --)
              guard_end_opts=1
              shift
              continue
              ;;
            --no-verify)
              block 'Bypassing commit hooks with --no-verify is prohibited.'
              ;;
            --message|--file|--reedit-message|--reuse-message|--fixup|--squash|--author|--date|--template|--cleanup|--untracked-files|--trailer)
              [ "$guard_q" = "U" ] && [ $# -gt 1 ] && shift
              shift
              continue
              ;;
            --*)
              shift
              continue
              ;;
            -?*)
              guard_scan_short_cluster "${guard_val#-}" "$guard_q" "n" "mFCctuS"
              case $? in
                0) block 'Bypassing commit hooks with -n/--no-verify is prohibited.' ;;
                2) [ $# -gt 1 ] && shift ;;
              esac
              shift
              continue
              ;;
          esac
        fi
        shift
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
    guard_val="${1#?}"
    if [ "$guard_end_opts" -eq 0 ]; then
      case "$guard_val" in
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
        -?*)
          if matches "$guard_val" '^-[[:alpha:]]*r[[:alpha:]]*$'; then
            guard_rec=1
          fi
          shift
          continue
          ;;
      esac
    fi
    if matches "$guard_val" '^(/+[*]?|~/*[*]?|\$HOME/*[*]?|\$\{HOME\}/*[*]?|\.{1,2}/*[*]?)$'; then
      guard_danger=1
    fi
    shift
  done
  if [ "$guard_rec" -eq 1 ] && [ "$guard_danger" -eq 1 ]; then
    block 'Recursive deletion of root, home, or workspace root.'
  fi
}

guard_check_segment() {
  guard_piped="$1"
  shift

  # Strip leading shell control keywords, KEY=VALUE env assignments, and
  # wrapper commands along with their leading flags.
  while [ $# -gt 0 ]; do
    guard_q="${1%"${1#?}"}"
    guard_val="${1#?}"
    case "$guard_val" in
      if|then|elif|else|do|while|until|'!')
        shift
        continue
        ;;
      *=*)
        if matches_cs "$guard_val" '^[A-Za-z_][A-Za-z0-9_]*='; then
          shift
          continue
        fi
        ;;
      sudo)
        shift
        while [ $# -gt 0 ]; do
          guard_w="${1#?}"
          case "$guard_w" in
            --) shift; break ;;
            -u|-g|-C|-p|-r|-t|-h|-U|-T) shift; [ $# -gt 0 ] && shift ;;
            -*) shift ;;
            *) break ;;
          esac
        done
        continue
        ;;
      env)
        shift
        while [ $# -gt 0 ]; do
          guard_w="${1#?}"
          case "$guard_w" in
            --) shift; break ;;
            -u|-C|-S) shift; [ $# -gt 0 ] && shift ;;
            -*) shift ;;
            *=*)
              if matches_cs "$guard_w" '^[A-Za-z_][A-Za-z0-9_]*='; then
                shift
              else
                break
              fi
              ;;
            *) break ;;
          esac
        done
        continue
        ;;
      command|nohup|time|exec)
        shift
        while [ $# -gt 0 ]; do
          case "${1#?}" in
            --) shift; break ;;
            -*) shift ;;
            *) break ;;
          esac
        done
        continue
        ;;
      nice)
        shift
        while [ $# -gt 0 ]; do
          case "${1#?}" in
            --) shift; break ;;
            -n) shift; [ $# -gt 0 ] && shift ;;
            -*) shift ;;
            *) break ;;
          esac
        done
        continue
        ;;
      xargs)
        shift
        while [ $# -gt 0 ]; do
          case "${1#?}" in
            --) shift; break ;;
            -I|-L|-n|-P|-d|-E|-s) shift; [ $# -gt 0 ] && shift ;;
            -*) shift ;;
            *) break ;;
          esac
        done
        continue
        ;;
    esac
    break
  done
  [ $# -gt 0 ] || return 0

  guard_cmd_raw="${1#?}"
  guard_cmd="${guard_cmd_raw##*/}"
  shift

  case "$guard_cmd" in
    git)
      guard_check_git "$@"
      ;;
    rm)
      guard_check_rm "$@"
      ;;
    grep|egrep|fgrep|rg|ag|ack)
      # Read-only search tools: ignore SQL words inside search patterns.
      ;;
    echo|printf)
      # Exempt plain output, but inspect when piped into a downstream command
      # (for example `echo "DROP TABLE users;" | psql mydb`).
      if [ "$guard_piped" -eq 1 ]; then
        guard_joined="$guard_cmd"
        for guard_t in "$@"; do
          guard_joined="$guard_joined ${guard_t#?}"
        done
        if matches "$guard_joined" '(^|[^[:alnum:]_])drop[[:space:]]+(table|database)([[:space:];]|$)'; then
          block 'Destructive SQL DROP command.'
        fi
      fi
      ;;
    *)
      guard_joined="$guard_cmd"
      for guard_t in "$@"; do
        guard_joined="$guard_joined ${guard_t#?}"
      done
      if matches "$guard_joined" '(^|[^[:alnum:]_])drop[[:space:]]+(table|database)([[:space:];]|$)'; then
        block 'Destructive SQL DROP command.'
      fi
      ;;
  esac
}

guard_nl='
'
guard_us=$(printf '\037')
# Strip the leading "__OK__" sentinel line.
case "$guard_parsed" in
  *"$guard_nl"*) guard_rest="${guard_parsed#*"$guard_nl"}" ;;
  *) guard_rest="" ;;
esac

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
  IFS="$guard_us"
  set -f
  # shellcheck disable=SC2086
  set -- $guard_line
  set +f
  IFS="$guard_old_ifs"
  guard_check_segment "$@"
done

exit 0
