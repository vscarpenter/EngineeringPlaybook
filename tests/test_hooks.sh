#!/usr/bin/env bash
# Tests for the hook commands in .claude/settings.json.
#
#   bash tests/test_hooks.sh                      test the shipped hooks
#   HOOK_SH=dash bash tests/test_hooks.sh         run the hooks under another shell
#   SETTINGS=/path/to/settings.json bash tests/test_hooks.sh
#
# Each hook runs in a throwaway project against stub tools that record how they
# were called. No real npm, tsc, or biome runs, and nothing touches the network.
# The one rule under test: a hook acts only on what is already present. It never
# fetches a tool, and it never runs a tool that installs what it audits.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETTINGS="${SETTINGS:-$ROOT/.claude/settings.json}"
HOOKS_DIR="${HOOKS_DIR:-$ROOT/.claude/hooks}"
REQUESTED_SH="${HOOK_SH:-sh}"
HOOK_SH="$(command -v "$REQUESTED_SH")" || { echo "no such shell: $REQUESTED_SH" >&2; exit 1; }
command -v jq >/dev/null || { echo "these tests need jq, as the hooks do" >&2; exit 1; }
SANDBOX="$(mktemp -d)" || exit 1
[ -d "$SANDBOX" ] || exit 1
trap 'rm -rf "$SANDBOX"' EXIT

PASSED=0
FAILED=0
PROBLEMS=""
PROJECTS=0

# Find a hook command by a word that only that command contains. Indexes would
# break the day someone reorders the hooks.
hook() { # hook <event> <word>
  jq -r --arg e "$1" --arg w "$2" \
    '[.hooks[$e][].hooks[].command | select(contains($w))][0] // empty' "$SETTINGS"
}

FORMAT="$(hook PostToolUse format-biome.sh)"
[ -n "$FORMAT" ] || FORMAT="$(hook PostToolUse biome)"
AUDIT="$(hook PostToolUse audit-npm.sh)"
[ -n "$AUDIT" ] || AUDIT="$(hook PostToolUse audit)"
STOP="$(hook Stop stop-verify.sh)"
[ -n "$STOP" ] || STOP="$(hook Stop stop_hook_active)"
SESSION="$(hook SessionStart session-start.sh)"
[ -n "$SESSION" ] || SESSION="$(hook SessionStart tasks/lessons.md)"
PRE="$(hook PreToolUse guard-bash.sh)"
[ -n "$PRE" ] || PRE="$(hook PreToolUse Blocked)"

# The hook's PATH holds the stubs and links to the few real tools the hooks
# use. A real npm, npx, or pip-audit on this machine can never satisfy a test.
new_project() { # new_project [folder name]
  PROJECTS=$((PROJECTS + 1))
  PROJ="$SANDBOX/${1:-project}-$PROJECTS"
  BIN="$PROJ/.stub-bin"
  CALLS="$PROJ/.calls"
  RUN_DIR="$PROJ"
  PROJECT_DIR_VALUE="$PROJ"
  mkdir -p "$BIN" "$PROJ/src"
  if [ -d "$HOOKS_DIR" ]; then
    mkdir -p "$PROJ/.claude/hooks"
    cp "$HOOKS_DIR"/*.inc "$PROJ/.claude/hooks/"
    cp "$HOOKS_DIR"/*.sh "$PROJ/.claude/hooks/" 2>/dev/null || true
  fi
  : >"$PROJ/src/a.js"
  PHYSICAL_PROJ="$(cd "$PROJ" && pwd -P)"
  : >"$CALLS"
  for tool in jq grep cat git awk tail head tr; do
    real="$(command -v "$tool")" && ln -s "$real" "$BIN/$tool"
  done
}

# A stub logs its name, each argument in its own brackets, and its working
# directory. Brackets matter: an unquoted path with a space shows up as two.
stub() { # stub <path> <exit code> [stdout text]
  mkdir -p "$(dirname "$1")"
  cat >"$1" <<EOF
#!/bin/sh
line="$(basename "$1")"
for arg in "\$@"; do line="\$line [\$arg]"; done
echo "\$line" >>"$CALLS"
echo "$(basename "$1") ran in \$(pwd -P)" >>"$CALLS.cwd"
[ -n "${3:-}" ] && echo "${3:-}"
exit $2
EOF
  chmod +x "$1"
}

run_hook() { # run_hook <command> <stdin json>
  (
    cd "$RUN_DIR" || exit 99
    printf '%s' "$2" |
      env -i PATH="$BIN" CLAUDE_PROJECT_DIR="$PROJECT_DIR_VALUE" "$HOOK_SH" -c "$1" \
        >"$PROJ/.out" 2>"$PROJ/.err"
  )
  STATUS=$?
}

wrote() { jq -cn --arg p "$1" '{tool_input: {file_path: $p}}'; }
ran() { jq -cn --arg c "$1" '{tool_input: {command: $c}}'; }
calls() { tr '\n' ';' <"$CALLS"; }
problem() { PROBLEMS="$PROBLEMS        $1"$'\n'; }

expect_status() { [ "$STATUS" -eq "$1" ] || problem "exit status was $STATUS, expected $1"; }
expect_called() { grep -qxF -- "$1" "$CALLS" || problem "expected exactly [$1], saw [$(calls)]"; }
expect_no_call() { ! grep -Eq -- "^$1( |\$)" "$CALLS" || problem "must never call [$1], saw [$(calls)]"; }
expect_no_calls() { [ ! -s "$CALLS" ] || problem "expected no tool to run, saw [$(calls)]"; }
expect_ran_in() { grep -qxF -- "$1 ran in $(cd "$2" && pwd -P)" "$CALLS.cwd" 2>/dev/null || problem "$1 did not run in $2"; }
expect_err() { grep -qF -- "$1" "$PROJ/.err" || problem "stderr lacks [$1]"; }
expect_out() { grep -qF -- "$1" "$PROJ/.out" || problem "stdout lacks [$1]"; }

t() { # t <test function>
  PROBLEMS=""
  "$1"
  if [ -z "$PROBLEMS" ]; then
    PASSED=$((PASSED + 1))
    echo "pass  $1"
  else
    FAILED=$((FAILED + 1))
    echo "FAIL  $1"
    printf '%s' "$PROBLEMS"
  fi
}

js_project() { # a JavaScript project with a test script, and a suite that passes
  new_project "${1:-project}"
  echo '{"scripts": {"test": "node --test"}}' >"$PROJ/package.json"
  stub "$BIN/npm" 0
  stub "$BIN/npx" 0
}

with_lockfile() { echo '{}' >"$PROJ/${1:-package-lock.json}"; }

with_typescript() { # with_typescript <tsc exit code>
  echo '{}' >"$PROJ/tsconfig.json"
  stub "$PROJ/node_modules/.bin/tsc" "$1"
}

# --- Stop ---------------------------------------------------------------------

should_exit_2_when_the_type_check_fails() {
  js_project
  with_typescript 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 2
}

should_name_the_type_check_in_its_message() {
  js_project
  with_typescript 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_err "type check"
}

should_never_call_npx_when_typescript_is_absent() {
  js_project
  echo '{}' >"$PROJ/tsconfig.json"
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_call npx
}

should_skip_the_type_check_when_there_is_no_tsconfig() {
  js_project
  stub "$PROJ/node_modules/.bin/tsc" 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_call tsc
}

should_exit_0_when_stop_hook_active_is_true() {
  js_project
  stub "$BIN/npm" 1
  run_hook "$STOP" '{"stop_hook_active": true}'
  expect_status 0
  expect_no_calls
}

should_exit_0_when_there_is_no_package_json() {
  new_project
  stub "$BIN/npm" 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
}

should_do_nothing_when_npm_is_missing() {
  new_project
  echo '{"scripts": {"test": "node --test"}}' >"$PROJ/package.json"
  with_typescript 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
}

should_exit_0_when_jq_is_missing_in_stop_hook() {
  js_project
  rm "$BIN/jq"
  run_hook "$STOP" '{"stop_hook_active": true}'
  expect_status 0
  expect_no_calls
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
}

should_report_the_requested_missing_shell_name() {
  new_project
  err="$(HOOK_SH=nonexistent-shell-xyz bash "$ROOT/tests/test_hooks.sh" 2>&1 >/dev/null)"
  rc=$?
  [ "$rc" -ne 0 ] || problem "missing HOOK_SH must exit non-zero"
  printf '%s\n' "$err" | grep -qF -- "no such shell: nonexistent-shell-xyz" || problem "expected missing shell name in [$err]"
}

# A trailing comma must not end the session ungated. Before the test-script
# guard, npm test failed here and the hook blocked. It still has to.
should_block_when_package_json_does_not_parse() {
  js_project
  echo '{"scripts": {"test": "node --test"},}' >"$PROJ/package.json"
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "package.json"
}

should_reject_invalid_manifest_shape() {
  js_project
  with_typescript 0
  for data in '' '  ' 'null' '[]' '{}{}' '{"scripts":true}' '{"scripts":{"test":42}}'; do
    printf '%s' "$data" >"$PROJ/package.json"
    run_hook "$STOP" '{}'
    expect_status 2
    expect_err "package.json"
    expect_no_calls
  done
}

should_do_nothing_for_the_npm_init_placeholder_script() {
  js_project
  echo '{"scripts": {"test": "echo \"Error: no test specified\" && exit 1"}}' >"$PROJ/package.json"
  stub "$BIN/npm" 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
}

# The spec names one place for each tool. A helpful fallback to whatever tsc
# or biome sits on PATH would bring back the defect this change removes.
should_never_fall_back_to_a_tool_on_the_path() {
  js_project
  echo '{}' >"$PROJ/tsconfig.json"
  stub "$BIN/tsc" 1
  stub "$BIN/biome" 0
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_call tsc
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_no_call biome
}

should_do_nothing_when_there_is_no_test_script() {
  js_project
  echo '{"scripts": {"build": "tsc"}}' >"$PROJ/package.json"
  stub "$BIN/npm" 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
}

should_exit_2_when_the_tests_fail() {
  js_project
  stub "$BIN/npm" 1
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "test suite"
}

should_exit_0_when_tests_and_types_pass() {
  js_project
  with_typescript 0
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  expect_called "npm [test]"
  expect_called "tsc [--noEmit]"
  [ "$(calls)" = "npm [test];tsc [--noEmit];" ] || problem "unexpected verification order"
  expect_ran_in npm "$PROJ"
}

# --- Audit --------------------------------------------------------------------

should_skip_npm_audit_when_there_is_no_lockfile() {
  js_project
  run_hook "$AUDIT" "$(wrote "$PROJ/package.json")"
  expect_status 0
  expect_no_calls
}

should_run_npm_audit_high_when_a_lockfile_exists() {
  js_project
  with_lockfile
  run_hook "$AUDIT" "$(wrote "$PROJ/package.json")"
  expect_status 0
  expect_called "npm [audit] [--audit-level=high]"
  expect_ran_in npm "$PROJ"
}

should_accept_a_shrinkwrap_as_the_lockfile() {
  js_project
  with_lockfile npm-shrinkwrap.json
  run_hook "$AUDIT" "$(wrote "$PROJ/npm-shrinkwrap.json")"
  expect_status 0
  expect_called "npm [audit] [--audit-level=high]"
}

# pip-audit resolves a requirements file by installing it, so the hook must
# never run it, even when it is installed and a Python manifest changes.
should_never_run_pip_audit() {
  js_project
  with_lockfile
  stub "$BIN/pip-audit" 0
  for manifest in requirements.txt requirements-dev.txt pyproject.toml uv.lock; do
    run_hook "$AUDIT" "$(wrote "$PROJ/$manifest")"
    expect_status 0
  done
  expect_no_calls
}

should_ignore_a_near_miss_file_name() {
  js_project
  with_lockfile
  for name in my-package.json tsconfig.package.json package.json.bak docs/package.json.md; do
    run_hook "$AUDIT" "$(wrote "$PROJ/$name")"
    expect_status 0
  done
  expect_no_calls
}

should_ignore_a_manifest_under_node_modules() {
  js_project
  with_lockfile
  run_hook "$AUDIT" "$(wrote "$PROJ/node_modules/left-pad/package.json")"
  expect_status 0
  expect_no_calls
}

should_ignore_a_manifest_outside_the_project() {
  js_project
  with_lockfile
  run_hook "$AUDIT" "$(wrote "$SANDBOX/elsewhere/package.json")"
  expect_status 0
  expect_no_calls
}

should_skip_the_audit_when_npm_is_missing() {
  new_project
  echo '{}' >"$PROJ/package.json"
  with_lockfile
  run_hook "$AUDIT" "$(wrote "$PROJ/package.json")"
  expect_status 0
}

# "$p"/* is a text match, so these two would pass it without a second check.
should_ignore_a_path_that_climbs_out_of_the_project() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  run_hook "$AUDIT" "$(wrote "$PROJ/../elsewhere/package.json")"
  expect_status 0
  run_hook "$FORMAT" "$(wrote "$PROJ/src/../../elsewhere/a.js")"
  expect_status 0
  expect_no_calls
}

should_ignore_a_sibling_folder_with_the_same_prefix() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  run_hook "$AUDIT" "$(wrote "$PROJ-backup/package.json")"
  run_hook "$FORMAT" "$(wrote "$PROJ-backup/src/a.js")"
  expect_status 0
  expect_no_calls
}

should_ignore_a_file_that_is_not_a_manifest() {
  js_project
  with_lockfile
  run_hook "$AUDIT" "$(wrote "$PROJ/src/index.js")"
  expect_status 0
  expect_no_calls
}

should_exit_2_and_show_findings_when_an_audit_fails() {
  js_project
  with_lockfile
  stub "$BIN/npm" 1 "1 high severity vulnerability in left-pad"
  run_hook "$AUDIT" "$(wrote "$PROJ/package-lock.json")"
  expect_status 2
  expect_err "left-pad"
  expect_err "npm audit failed or found issues"
}

# --- Format -------------------------------------------------------------------

should_never_call_npx_when_biome_is_absent() {
  js_project
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_status 0
  expect_no_calls
}

should_run_the_local_biome_on_the_written_file() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_status 0
  expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/a.js]"
  expect_no_call npx
}

# Biome finds its config from the working directory, and Claude's working
# directory follows its last cd. From anywhere else Biome would use defaults.
should_run_biome_from_the_project_root() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  RUN_DIR="$SANDBOX"
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_status 0
  expect_ran_in biome "$PROJ"
}

should_ignore_a_file_outside_the_project() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  run_hook "$FORMAT" "$(wrote "$SANDBOX/elsewhere/settings.json")"
  expect_status 0
  expect_no_calls
}

should_exit_0_when_the_formatter_fails() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 1
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_status 0
}

# --- Every hook ---------------------------------------------------------------

should_work_when_the_project_path_has_spaces() {
  js_project "my project"
  with_typescript 1
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 2
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/a.js]"
  run_hook "$AUDIT" "$(wrote "$PROJ/package.json")"
  expect_called "npm [audit] [--audit-level=high]"
  expect_ran_in npm "$PROJ"
}

should_work_when_the_project_dir_ends_in_a_slash() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  PROJECT_DIR_VALUE="$PROJ/"
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/a.js]"
  run_hook "$AUDIT" "$(wrote "$PROJ/package.json")"
  expect_called "npm [audit] [--audit-level=high]"
}

# Unquoted, "$p" would be a glob pattern, and [p] would match a plain p.
should_work_when_the_project_path_has_glob_characters() {
  js_project "my [p]roject"
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/a.js]"
  run_hook "$AUDIT" "$(wrote "$SANDBOX/my project-$PROJECTS/package.json")"
  expect_no_call npm
}

should_pass_a_path_with_a_quote_as_one_argument() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  : >"$PROJ/src/it's \"odd\".js"
  run_hook "$FORMAT" "$(wrote "$PROJ/src/it's \"odd\".js")"
  expect_status 0
  expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/it's \"odd\".js]"
}

# With the variable unset, a bare cd "" succeeds and the hook would act on
# whatever folder it happens to be in.
should_exit_0_when_the_project_dir_is_unset() {
  js_project
  with_typescript 1
  with_lockfile
  stub "$BIN/npm" 1
  stub "$PROJ/node_modules/.bin/biome" 0
  PROJECT_DIR_VALUE=""
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 0
  run_hook "$AUDIT" "$(wrote "$PROJ/package.json")"
  expect_status 0
  run_hook "$FORMAT" "$(wrote "$PROJ/src/a.js")"
  expect_status 0
  expect_no_calls
}

should_hold_no_npx_in_settings() {
  new_project
  ! grep -q 'npx' "$SETTINGS" || problem "settings.json calls npx, which fetches a package that is not installed"
  for dir in "$HOOKS_DIR" "$ROOT/examples/hooks"; do
    [ -d "$dir" ] || continue
    for script in "$dir"/*.sh; do
      [ -f "$script" ] || continue
      ! grep -Eq '(^|[^[:alnum:]_])npx([^[:alnum:]_]|$)' "$script" || problem "$script calls npx"
    done
  done
}

should_hold_no_pip_audit_in_settings() {
  new_project
  ! grep -q 'pip-audit' "$SETTINGS" || problem "settings.json calls pip-audit, which installs what it audits"
  for dir in "$HOOKS_DIR" "$ROOT/examples/hooks"; do
    [ -d "$dir" ] || continue
    for script in "$dir"/*.sh; do
      [ -f "$script" ] || continue
      ! grep -q 'pip-audit' "$script" || problem "$script calls pip-audit"
    done
  done
}

should_invoke_modular_hook_scripts_from_settings() {
  new_project
  for script in guard-bash.sh format-biome.sh audit-npm.sh session-start.sh stop-verify.sh; do
    grep -qF ".claude/hooks/$script" "$SETTINGS" || problem "settings.json does not invoke .claude/hooks/$script"
    [ -f "$HOOKS_DIR/$script" ] || problem "missing hook script $HOOKS_DIR/$script"
  done
}

should_fail_closed_when_guard_bash_script_is_missing() {
  new_project
  rm -f "$PROJ/.claude/hooks/guard-bash.sh"
  run_hook "$PRE" "$(ran 'npm test')"
  expect_status 2
  expect_err "Blocked"
}

should_include_bounded_failure_output_from_stop_hook() {
  js_project
  cat >"$BIN/npm" <<'EOF'
#!/bin/sh
i=1
while [ "$i" -le 60 ]; do
  echo "test-failure-line-$i" >&2
  i=$((i + 1))
done
exit 1
EOF
  chmod +x "$BIN/npm"
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "test-failure-line-60"
  expect_err "Verification and review"
  lines=$(wc -l <"$PROJ/.err" | tr -d '[:space:]')
  [ "$lines" -le 35 ] || problem "stop hook test stderr exceeded 35 lines ($lines)"

  # Also verify bounded diagnostics on tsc --noEmit failure.
  stub "$BIN/npm" 0
  echo '{}' >"$PROJ/tsconfig.json"
  mkdir -p "$PROJ/node_modules/.bin"
  cat >"$PROJ/node_modules/.bin/tsc" <<'EOF'
#!/bin/sh
i=1
while [ "$i" -le 60 ]; do
  echo "src/file.ts($i,1): error TS2322: type mismatch $i" >&2
  i=$((i + 1))
done
exit 1
EOF
  chmod +x "$PROJ/node_modules/.bin/tsc"
  run_hook "$STOP" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "TS2322: type mismatch 60"
  expect_err "Verification and review"
  tsc_lines=$(wc -l <"$PROJ/.err" | tr -d '[:space:]')
  [ "$tsc_lines" -le 35 ] || problem "stop hook tsc stderr exceeded 35 lines ($tsc_lines)"
}

should_handle_shell_comments_with_apostrophes_without_disabling_guard() {
  new_project
  for command in \
    $'# don\'t push to main\ngit push --force origin main' \
    $'# it\'s safe\nrm -rf /' \
    $'echo ok # don\'t panic\ngit reset --hard HEAD~1'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard bypassed after apostrophe comment [$command]"
    expect_err "Blocked"
  done
  for command in \
    'git commit -m "fix" # note: --no-verify' \
    '# just a comment'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard falsely blocked comment [$command]"
  done
}

should_not_bypass_git_guards_with_empty_quoted_arguments() {
  new_project
  for command in \
    'git commit --allow-empty-message -m "" --no-verify' \
    'git commit -m "" --no-verify' \
    'git commit -m "" -n' \
    'git -C "" push --force origin main'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard bypassed with empty quoted arg [$command]"
    expect_err "Blocked"
  done
}

should_handle_quoted_git_options_without_bypass_or_false_positives() {
  new_project
  for command in \
    'git "-C" . push --force origin main' \
    'git "-C" /tmp reset --hard HEAD~1' \
    'git "-c" core.hooksPath=/dev/null commit -m wip' \
    'git "-c" user.name=foo push --force origin main' \
    'git "--git-dir" .git push --force origin main' \
    'git "--work-tree" . push --force origin main'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard bypassed via quoted git option [$command]"
    expect_err "Blocked"
  done
  for command in \
    'git commit "-m" "-n"' \
    'git commit "--message" "-n"' \
    'git tag -a v1 "-m" "-d"' \
    'git push "--push-option" "+foo" origin main'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard falsely blocked quoted git option [$command]"
  done
}

should_not_treat_optional_arg_or_boolean_git_flags_as_consuming_next_arg() {
  new_project
  for command in \
    'git commit -S -n -m wip' \
    'git commit -S --no-verify -m wip' \
    'git commit -aS -n -m wip' \
    'git commit -u -n -m wip' \
    'git commit -u --no-verify -m wip' \
    'git commit --untracked-files --no-verify -m wip' \
    'git branch -mf old new' \
    'git branch -cf old new' \
    'git branch -C old new'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard bypassed via optional-arg/boolean flag [$command]"
    expect_err "Blocked"
  done
  for command in \
    'git commit -Skeyn123 -m "fix"' \
    'git branch -m old new' \
    'git branch -c old new' \
    'git branch -u origin/main'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard falsely blocked valid flag [$command]"
  done
}

should_not_split_segments_on_redirection_ampersands() {
  new_project
  for command in \
    'echo "DROP TABLE users;" 2>&1 | psql mydb' \
    'git push 2>&1 --force origin main' \
    'git commit >/dev/null 2>&1 --no-verify -m wip' \
    'git reset >/dev/null 2>&1 --hard HEAD~1' \
    'rm 2>&1 -rf /' \
    'rm -rf 2>&1 /' \
    'git push &>/dev/null --force origin main'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard bypassed via redirection ampersand [$command]"
    expect_err "Blocked"
  done
}

should_elide_backslash_newline_continuations() {
  new_project
  for command in \
    $'git \\\n  push --force origin main' \
    $'git \\\n  commit --no-verify -m wip' \
    $'git \\\n  reset --hard HEAD~1' \
    $'sudo \\\n  rm -rf /' \
    $'\\\nrm -rf /' \
    $'g\\\nit push --force origin main'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard bypassed via line continuation [$command]"
    expect_err "Blocked"
  done
}

should_work_without_awk_on_path() {
  new_project
  rm -f "$BIN/awk"
  for command in \
    'git commit -m "fix typo"' \
    'git tag -a v1 -m "release"' \
    'git clean -n' \
    'git branch -v'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard failed without awk on [$command]"
  done
  run_hook "$PRE" "$(ran 'git push -f origin main')"
  expect_status 2
  expect_err "Blocked"
}

should_block_config_env_groups_subshells_long_wrappers_ansi_c_and_force_tags() {
  new_project
  for command in \
    'EV=/dev/null git --config-env=core.hooksPath=EV commit -m wip' \
    'EV=/dev/null git --config-env core.hooksPath=EV commit -m wip' \
    '{ rm -rf /; }' \
    '{ git push --force origin main; }' \
    '(rm -rf /)' \
    '(git push --force origin main)' \
    'sudo --user root rm -rf /' \
    'env --unset PATH rm -rf /' \
    'xargs --max-args 1 rm -rf /' \
    'xargs -a file rm -rf /' \
    'exec -a foo rm -rf /' \
    $'echo $\'don\\\'t\'\nrm -rf /' \
    $'echo $\'it\\\'s ok\' && git push --force origin main' \
    'git checkout .//' \
    'git restore .//' \
    'git checkout -B main' \
    'git tag -f v1'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
    expect_err "Blocked"
  done
}

should_block_piped_sql_drops_shell_keywords_and_wrapped_commands() {
  new_project
  for command in \
    'echo "DROP TABLE users;" | psql mydb' \
    $'printf "DROP DATABASE prod;\\n" | mysql' \
    'if true; then rm -rf /; fi' \
    'sudo -u root rm -rf /' \
    'env -i git push --force origin main' \
    'command -p rm -rf /' \
    'nohup git push --force origin main' \
    'time rm -rf /' \
    'xargs rm -rf /'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
    expect_err "Blocked"
  done
}

should_allow_valid_git_commands_with_attached_option_values_and_double_dash() {
  new_project
  for command in \
    'git commit -m"rename"' \
    'git commit -m"init"' \
    'git commit -am"done"' \
    'git commit -uno -m "fix"' \
    'git commit -unormal -m "fix"' \
    'git tag -a v1 -m"updated"' \
    'git tag -a v1 -m "-d"' \
    'git push -ofoo origin main' \
    'git branch -u origin/main' \
    'git commit -m "fix" -- -n'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard falsely blocked valid git command [$command]"
  done
}

should_block_hooks_path_bypass_multi_slash_rm_and_pathspec_wipe() {
  new_project
  for command in \
    'git -c core.hooksPath=/dev/null commit -m "wip"' \
    'rm -rf .//' \
    'rm -rf ~//' \
    'git checkout HEAD . README.md' \
    'git restore --worktree :/'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
    expect_err "Blocked"
  done
}

should_allow_benign_commands_mentioning_blocked_phrases() {
  new_project
  for command in \
    'grep -n "drop table" tests/test_hooks.sh' \
    'echo "git push --force"' \
    'git commit -m "block git push --force in hook"' \
    'git commit -am "--no-verify docs note"' \
    'git branch -m old-branch new-branch' \
    'rm -rf ./build && rm -f ~'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard falsely blocked [$command]"
  done
}

should_block_tag_clean_branch_force_worktree_wipe_and_no_verify() {
  new_project
  for command in \
    'git tag -d v1.0' \
    'git tag --delete v1.0' \
    'git branch -f main HEAD~5' \
    'git branch -M main' \
    'git clean -fd' \
    'git clean --force' \
    'git checkout -- .' \
    'git restore .' \
    'git commit --no-verify -m "wip"' \
    'git commit -n -m "wip"' \
    'git push --no-verify origin feat/x' \
    'rm -rf .' \
    'rm -rf ..'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
    expect_err "Blocked"
  done
}

should_block_direct_git_commit_on_main_or_master_and_allow_on_task_branch() {
  new_project
  git -C "$PROJ" init -q -b main
  run_hook "$PRE" "$(ran 'git commit -m "wip"')"
  expect_status 2
  expect_err "Blocked"
  git -C "$PROJ" checkout -q -b master
  run_hook "$PRE" "$(ran 'git commit -m "wip"')"
  expect_status 2
  git -C "$PROJ" checkout -q -b feat/test-branch
  run_hook "$PRE" "$(ran 'git commit -m "wip"')"
  expect_status 0
}

# --- Destructive-command guard and session context -----------------------------

should_block_a_forced_push_and_a_hard_reset() {
  new_project
  run_hook "$PRE" "$(ran 'git push --force origin main')"
  expect_status 2
  expect_err "Blocked"
  run_hook "$PRE" "$(ran 'git push -f origin main')"
  expect_status 2
  run_hook "$PRE" "$(ran 'git reset --hard HEAD~1')"
  expect_status 2
}

should_allow_an_ordinary_push_and_a_test_run() {
  new_project
  run_hook "$PRE" "$(ran 'git push origin main')"
  expect_status 0
  run_hook "$PRE" "$(ran 'npm test')"
  expect_status 0
}

should_print_lessons_and_list_task_notes_at_session_start() {
  new_project
  mkdir -p "$PROJ/tasks/issue-42" "$PROJ/tasks/issue-7"
  echo "PLAN-MARKER" >"$PROJ/tasks/issue-42/todo.md"
  echo "SPEC-MARKER" >"$PROJ/tasks/issue-7/spec.md"
  echo "LESSON-MARKER" >"$PROJ/tasks/lessons.md"
  run_hook "$SESSION" '{}'
  expect_status 0
  expect_out "LESSON-MARKER"
  expect_out "Task notes: tasks/issue-42/todo.md"
  # The hook names each notes file. The agent opens the one for its own task.
  ! grep -qF -- "PLAN-MARKER" "$PROJ/.out" || problem "stdout must list task notes, not print them"
  ! grep -qF -- "issue-7" "$PROJ/.out" || problem "a task folder without todo.md must not be listed"
}

should_print_lessons_without_any_task_folder() {
  new_project
  mkdir -p "$PROJ/tasks"
  echo "LESSON-MARKER" >"$PROJ/tasks/lessons.md"
  run_hook "$SESSION" '{}'
  expect_status 0
  expect_out "LESSON-MARKER"
  ! grep -qF -- "Task notes:" "$PROJ/.out" || problem "no task notes exist, so none may be listed"
}

should_list_task_notes_when_paths_have_spaces() {
  new_project "my project"
  mkdir -p "$PROJ/tasks/issue 42"
  echo "PLAN-MARKER" >"$PROJ/tasks/issue 42/todo.md"
  echo "LESSON-MARKER" >"$PROJ/tasks/lessons.md"
  run_hook "$SESSION" '{}'
  expect_status 0
  expect_out "LESSON-MARKER"
  grep -qxF -- "Task notes: tasks/issue 42/todo.md" "$PROJ/.out" || problem "a spaced path must stay one line, saw [$(tr '\n' ';' <"$PROJ/.out")]"
}

should_keep_backslashes_in_a_task_folder_name() {
  new_project
  mkdir -p "$PROJ/tasks/a\\nb"
  : >"$PROJ/tasks/a\\nb/todo.md"
  run_hook "$SESSION" '{}'
  expect_status 0
  grep -qxF -- 'Task notes: tasks/a\nb/todo.md' "$PROJ/.out" || problem "a backslash in a folder name must print as written"
}

should_accept_a_project_directory_with_a_trailing_slash() {
  new_project
  mkdir -p "$PROJ/tasks"
  echo "LESSON-MARKER" >"$PROJ/tasks/lessons.md"
  PROJECT_DIR_VALUE="$PROJ/"
  RUN_DIR="$SANDBOX"
  run_hook "$SESSION" '{}'
  expect_status 0
  expect_out "LESSON-MARKER"
}

should_exit_cleanly_when_the_project_directory_does_not_exist() {
  new_project
  mkdir -p "$PROJ/tasks"
  echo "LESSON-MARKER" >"$PROJ/tasks/lessons.md"
  PROJECT_DIR_VALUE="$PROJ/missing"
  run_hook "$SESSION" '{}'
  expect_status 0
  ! grep -qF -- "LESSON-MARKER" "$PROJ/.out" || problem "a missing project directory must not fall back to the working directory"
}

should_do_nothing_at_session_start_without_a_project_directory() {
  new_project
  mkdir -p "$PROJ/tasks"
  echo "LESSON-MARKER" >"$PROJ/tasks/lessons.md"
  PROJECT_DIR_VALUE=""
  run_hook "$SESSION" '{}'
  expect_status 0
  ! grep -qF -- "LESSON-MARKER" "$PROJ/.out" || problem "an unset project directory must not fall back to the working directory"
}

should_start_a_session_cleanly_in_an_empty_project() {
  new_project
  run_hook "$SESSION" '{}'
  expect_status 0
}


# Destructive command strings are passed only to the guard. They are never run.
should_block_common_git_option_and_refspec_spellings() {
  new_project
  for command in \
    'git -C . push --force origin main' \
    'git -C "folder with spaces" push -f origin main' \
    'git -c color.ui=always push --force-with-lease origin main' \
    'git --git-dir=.git push --force-if-includes origin main' \
    'git push -vf origin main' \
    'git branch -d obsolete' \
    'git -C . branch -D obsolete' \
    'git branch --delete obsolete' \
    'git push origin --delete main' \
    'git push -d origin main' \
    'git push origin :main' \
    'git push origin +HEAD:main' \
    'git push origin +main' \
    'git push --mirror origin' \
    'git -C . reset --hard HEAD~1'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
    expect_err "Blocked"
  done
}

should_block_common_root_and_home_delete_spellings() {
  new_project
  for command in \
    'rm -rf /' \
    'rm -fr ~' \
    'rm -r -f "$HOME"' \
    'rm -f -r "${HOME}"/' \
    'rm --recursive --force ~/' \
    'rm --force --recursive "$HOME"/*' \
    'rm -rf /*' \
    'rm "$HOME" -rf'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
    expect_err "Blocked"
  done
}

should_block_lowercase_and_multiline_sql_drops() {
  new_project
  for command in 'psql -c "drop table users;"' 'mysql -e "DROP DATABASE example"' $'psql -c "drop\ntable users;"'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 2 ] || problem "guard allowed [$command]"
  done
}

should_allow_common_nondestructive_command_controls() {
  new_project
  for command in \
    'git -C . push origin main' \
    'git push --follow-tags origin main' \
    'git branch --show-current' \
    'git reset --soft HEAD~1' \
    'rm -rf ./build' \
    'rm -rf /tmp/build' \
    'psql -c "select * from users"' \
    'npm test'; do
    run_hook "$PRE" "$(ran "$command")"
    [ "$STATUS" -eq 0 ] || problem "guard blocked [$command]"
  done
}

should_fail_closed_on_invalid_command_payloads() {
  new_project
  for payload in \
    '' '{' '{}' 'null' '[]' '{"tool_input":{}}' \
    '{"tool_input":{"command":null}}' \
    '{"tool_input":{"command":false}}' \
    '{"tool_input":{"command":[]}}' \
    '{"tool_input":{"command":42}}' \
    '{"tool_input":{"command":""}}' \
    '{"tool_input":{"command":"   "}}' \
    '{"tool_input":{"command":"npm\u0000 test"}}' \
    '{"tool_input":{"command":"npm test"}} {}'; do
    run_hook "$PRE" "$payload"
    [ "$STATUS" -eq 2 ] || problem "guard allowed invalid payload [$payload]"
    expect_err "Blocked"
  done
}

should_fail_closed_when_jq_is_missing() {
  new_project
  rm "$BIN/jq"
  run_hook "$PRE" '{"tool_input":{"command":"npm test"}}'
  expect_status 2
  expect_err "jq"
}

should_fail_closed_when_grep_is_missing() {
  new_project
  rm "$BIN/grep"
  run_hook "$PRE" '{"tool_input":{"command":"npm test"}}'
  expect_status 2
  expect_err "grep"
}

should_fail_closed_when_the_command_matcher_errors() {
  new_project
  rm "$BIN/grep"
  stub "$BIN/grep" 2
  run_hook "$PRE" '{"tool_input":{"command":"npm test"}}'
  expect_status 2
  expect_err "Blocked"
}

should_ignore_a_final_file_symlink() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  for destination in "$PROJ/src/a.js" "$SANDBOX/external.js"; do
    : >"$destination"
    ln -s "$destination" "$PROJ/src/link.js"
    run_hook "$FORMAT" "$(wrote "$PROJ/src/link.js")"
    expect_status 0
    expect_no_calls
    rm "$PROJ/src/link.js"
  done
}

should_ignore_a_parent_symlink_leaving_the_project() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  mkdir -p "$SANDBOX/outside-$PROJECTS"
  : >"$SANDBOX/outside-$PROJECTS/a.js"
  : >"$SANDBOX/outside-$PROJECTS/package.json"
  ln -s "$SANDBOX/outside-$PROJECTS" "$PROJ/linked"
  run_hook "$FORMAT" "$(wrote "$PROJ/linked/a.js")"
  expect_status 0
  run_hook "$AUDIT" "$(wrote "$PROJ/linked/package.json")"
  expect_status 0
  expect_no_calls
}

should_allow_an_internal_parent_symlink_using_the_physical_path() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  ln -s "$PROJ/src" "$PROJ/linked"
  run_hook "$FORMAT" "$(wrote "$PROJ/linked/a.js")"
  expect_status 0
  expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/a.js]"
}

should_accept_both_spellings_of_a_symlinked_project_root() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  PROJECT_DIR_VALUE="$SANDBOX/project-alias-$PROJECTS"
  ln -s "$PROJ" "$PROJECT_DIR_VALUE"
  for root in "$PROJECT_DIR_VALUE" "$PHYSICAL_PROJ"; do
    : >"$CALLS"
    run_hook "$FORMAT" "$(wrote "$root/src/a.js")"
    expect_status 0
    expect_called "biome [format] [--write] [$PHYSICAL_PROJ/src/a.js]"
    run_hook "$AUDIT" "$(wrote "$root/package.json")"
    expect_status 0
    expect_called "npm [audit] [--audit-level=high]"
    expect_ran_in biome "$PROJ"
  done
}

should_ignore_node_modules_through_a_parent_symlink() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  mkdir -p "$PROJ/node_modules/dependency"
  : >"$PROJ/node_modules/dependency/a.js"
  : >"$PROJ/node_modules/dependency/package.json"
  ln -s "$PROJ/node_modules/dependency" "$PROJ/vendor"
  run_hook "$FORMAT" "$(wrote "$PROJ/vendor/a.js")"
  run_hook "$AUDIT" "$(wrote "$PROJ/vendor/package.json")"
  expect_status 0
  expect_no_calls
}

should_ignore_lexical_node_modules_even_when_it_links_inside() {
  js_project
  with_lockfile
  stub "$PROJ/node_modules/.bin/biome" 0
  : >"$PROJ/src/package.json"
  ln -s "$PROJ/src" "$PROJ/node_modules/linked"
  run_hook "$FORMAT" "$(wrote "$PROJ/node_modules/linked/a.js")"
  run_hook "$AUDIT" "$(wrote "$PROJ/node_modules/linked/package.json")"
  expect_status 0
  expect_no_calls
}

# The hooks append a sentinel before command substitution so trailing newlines
# in jq and pwd output remain part of the path, not output to be trimmed.
should_preserve_newlines_in_directory_and_file_names() {
  js_project $'project\nname'
  stub "$PROJ/node_modules/.bin/biome" 0
  directory=$'src\n'
  filename=$'a.js\n'
  mkdir -p "$PROJ/$directory"
  : >"$PROJ/$directory/$filename"
  run_hook "$FORMAT" "$(wrote "$PROJ/$directory/$filename")"
  expect_status 0
  expected="biome [format] [--write] [$PHYSICAL_PROJ/$directory/$filename]"
  [ "$(cat "$CALLS")" = "$expected" ] || problem "newline path was not preserved as one physical-path argument"
}

should_ignore_invalid_or_missing_written_files() {
  js_project
  stub "$PROJ/node_modules/.bin/biome" 0
  for payload in '{}' '{"tool_input":{"file_path":42}}' '{'; do
    run_hook "$FORMAT" "$payload"
    expect_status 0
  done
  run_hook "$FORMAT" "$(wrote "$PROJ/src/missing.js")"
  expect_status 0
  run_hook "$FORMAT" "$(wrote 'src/a.js')"
  expect_status 0
  expect_no_calls
}

# --- Multi-stack example hook templates ---------------------------------------

should_run_python_verify_example_hook_on_pytest_and_ruff() {
  script="$ROOT/examples/hooks/python-verify.sh"
  [ -f "$script" ] || { problem "missing $script"; return; }
  new_project
  echo '[project]' >"$PROJ/pyproject.toml"
  stub "$BIN/pytest" 0
  stub "$BIN/ruff" 0
  stub "$BIN/mypy" 1 "mypy should not run without mypy config"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
  expect_called "pytest"
  expect_called "ruff [check] [.]"
  expect_no_call mypy

  # When mypy is configured in pyproject.toml, it runs and reports bounded errors.
  printf '[project]\n[tool.mypy]\nstrict = true\n' >"$PROJ/pyproject.toml"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "mypy should not run"
  expect_err "Verification and review"

  # Prefer .venv/bin/pytest over PATH when executable.
  stub "$BIN/mypy" 0
  stub "$PROJ/.venv/bin/pytest" 1 "venv-pytest-failure"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "venv-pytest-failure"

  # Also honor [mypy] in setup.cfg when pyproject.toml has no [tool.mypy].
  rm -f "$PROJ/.venv/bin/pytest" "$PROJ/pyproject.toml"
  printf '[mypy]\nstrict = True\n' >"$PROJ/setup.cfg"
  stub "$BIN/pytest" 0
  stub "$BIN/mypy" 1 "setup-cfg-mypy-error"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "setup-cfg-mypy-error"

  run_hook ". \"$script\"" '{"stop_hook_active": true}'
  expect_status 0
  rm "$BIN/jq"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
  run_hook ". \"$script\"" '{"stop_hook_active": true}'
  expect_status 0
}

should_run_go_verify_example_hook_when_go_mod_exists() {
  script="$ROOT/examples/hooks/go-verify.sh"
  [ -f "$script" ] || { problem "missing $script"; return; }
  new_project
  stub "$BIN/go" 1 "FAIL pkg/a"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
  echo 'module example.com/app' >"$PROJ/go.mod"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "FAIL pkg/a"
  expect_err "Verification and review"
  run_hook ". \"$script\"" '{"stop_hook_active": true}'
  expect_status 0
  stub "$BIN/go" 0
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
  expect_called "go [test] [./...]"
  rm "$BIN/jq"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
}

should_run_rust_verify_example_hook_when_cargo_toml_exists() {
  script="$ROOT/examples/hooks/rust-verify.sh"
  [ -f "$script" ] || { problem "missing $script"; return; }
  new_project
  stub "$BIN/cargo" 1 "test failed"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
  expect_no_calls
  echo '[package]' >"$PROJ/Cargo.toml"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 2
  expect_err "test failed"
  expect_err "Verification and review"
  run_hook ". \"$script\"" '{"stop_hook_active": true}'
  expect_status 0
  stub "$BIN/cargo" 0
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
  expect_called "cargo [test]"
  rm "$BIN/jq"
  run_hook ". \"$script\"" '{"stop_hook_active": false}'
  expect_status 0
}

should_run_pnpm_audit_example_hook_only_on_pnpm_manifests() {
  script="$ROOT/examples/hooks/pnpm-audit.sh"
  [ -f "$script" ] || { problem "missing $script"; return; }
  new_project
  echo '{}' >"$PROJ/package.json"
  stub "$BIN/pnpm" 0
  # Without pnpm-lock.yaml, skips cleanly.
  run_hook ". \"$script\"" "$(wrote "$PROJ/package.json")"
  expect_status 0
  expect_no_calls
  echo 'lockfileVersion: 9.0' >"$PROJ/pnpm-lock.yaml"
  mkdir -p "$PROJ/node_modules/pkg" "$SANDBOX/elsewhere"
  echo '{}' >"$PROJ/node_modules/pkg/package.json"
  echo '{}' >"$SANDBOX/elsewhere/package.json"
  run_hook ". \"$script\"" "$(wrote "$PROJ/src/a.js")"
  expect_status 0
  run_hook ". \"$script\"" "$(wrote "$PROJ/node_modules/pkg/package.json")"
  expect_status 0
  run_hook ". \"$script\"" "$(wrote "$PROJ/../elsewhere/package.json")"
  expect_status 0
  expect_no_calls
  run_hook ". \"$script\"" "$(wrote "$PROJ/package.json")"
  expect_status 0
  expect_called "pnpm [audit] [--audit-level=high]"
  stub "$BIN/pnpm" 1 "1 high severity advisory"
  run_hook ". \"$script\"" "$(wrote "$PROJ/pnpm-lock.yaml")"
  expect_status 2
  expect_err "advisory"
}

should_run_secret_scan_example_hook_with_local_gitleaks_only() {
  script="$ROOT/examples/hooks/secret-scan.sh"
  [ -f "$script" ] || { problem "missing $script"; return; }
  new_project
  # Without gitleaks installed, must skip cleanly without downloading.
  run_hook ". \"$script\"" "$(ran 'git commit -m "test"')"
  expect_status 0
  expect_no_calls
  stub "$BIN/gitleaks" 1 "leaks found: aws-access-key REDACTED"
  # Non-commit Bash calls (including benign mentions of "git commit") are skipped.
  for benign in 'npm test' 'echo "git commit"' 'echo "git commit" && npm test' 'git log --grep="git commit"'; do
    run_hook ". \"$script\"" "$(ran "$benign")"
    [ "$STATUS" -eq 0 ] || problem "secret-scan falsely triggered on [$benign]"
  done
  expect_no_calls
  # Commit Bash calls run gitleaks with --redact so secrets never enter context.
  for commit_cmd in 'git commit -m "test"' 'git -C . commit -m "test"' 'echo ok && git commit -m "test"' 'git 2>&1 commit -m "test"' '{ git commit -m "test"; }'; do
    : >"$CALLS"
    run_hook ". \"$script\"" "$(ran "$commit_cmd")"
    [ "$STATUS" -eq 2 ] || problem "secret-scan missed [$commit_cmd]"
    expect_err "leaks found"
    expect_called "gitleaks [git] [--pre-commit] [--staged] [--redact] [--no-banner]"
  done
}

should_bound_failure_bytes_and_lines() {
  js_project
  with_lockfile
  cat > "$BIN/npm" <<'STUB'
#!/bin/sh
printf '%65536s' x
printf '\nAuthorization: Bearer synthetic-marker\nTOKEN=synthetic-marker\n'
printf '\033[31mrecent diagnostic ü\033[0m'
exit 7
STUB
  for event in "$STOP" "$AUDIT"; do
    run_hook "$event" "$(wrote "$PROJ/package.json")"
    expect_status 2
    expect_err "recent diagnostic ü"
    [ "$(wc -c <"$PROJ/.err")" -le 8192 ] || problem "more than 8192 bytes"
    [ "$(wc -l <"$PROJ/.err")" -le 31 ] || problem "more than 31 lines"
    ! grep -Eq "synthetic-marker|"$'\033' "$PROJ/.err" || problem "unsafe text emitted"
  done
}

should_suppress_sensitive_failure_payloads() {
  js_project
  with_lockfile
  for sample in fields block partial; do
    cat >"$BIN/npm" <<'STUB'
#!/bin/sh
case "$(cat sample)" in
  fields) printf '%s\n' 'npm ERR! _auth=synthetic-marker' 'https://alice:synthetic-marker@registry.example.invalid' ;;
  block) printf '%s\n' '-----BEGIN PRIVATE KEY-----' synthetic-marker '-----END PRIVATE KEY-----' ;;
  partial) printf '%s\n' '-----BEGIN OPENSSH PRIVATE KEY-----'
    printf '%10000s\n' x
    printf '%s\n' synthetic-marker '-----END OPENSSH PRIVATE KEY-----' ;;
esac
exit 7
STUB
    printf '%s\n' "$sample" >"$PROJ/sample"
    for event in "$STOP" "$AUDIT"; do
      run_hook "$event" "$(wrote "$PROJ/package.json")"
      expect_status 2
      expect_err '[redacted]'
      ! grep -Fq 'synthetic-marker' "$PROJ/.err" || problem "leaked $sample"
    done
  done
}

should_keep_failure_status_after_truncation() {
  js_project
  for cmd in 'exit 7' 'printf "%65536s" x; exit 1' 'kill -TERM $$'; do
    printf '#!/bin/sh\n%s\n' "$cmd" > "$BIN/npm"
    run_hook "$STOP" '{}'
    expect_status 2
    expect_err "test suite"
    expect_err "report"
    [ "$(wc -c <"$PROJ/.err")" -le 8192 ] || problem "oversized failure"
  done
  stub "$BIN/npm" 0
  run_hook "$STOP" '{}'
  expect_status 0
}

should_document_typecheck_skip_without_test_script() {
  js_project
  with_typescript 1
  echo '{}' > "$PROJ/package.json"
  run_hook "$STOP" '{}'
  expect_status 0
  expect_no_calls
}

should_distinguish_guard_denial_reasons() {
  new_project
  run_hook "$PRE" "$(ran 'git commit --no-verify')"
  expect_status 2
  expect_err "prohibited"
  ! grep -qi confirmation "$PROJ/.err" || problem "confirmation cannot clear a hard denial"
  run_hook "$PRE" "$(ran 'git push --force')"
  expect_status 2
  expect_err "human"
  run_hook "$PRE" 'invalid'
  expect_status 2
  expect_err "input"
  ! grep -qi confirmation "$PROJ/.err" || problem "invalid input needs repair"
  rm "$PROJ/.claude/hooks/guard-bash.sh"
  run_hook "$PRE" "$(ran 'git status')"
  expect_status 2
  expect_err "Restore"
}

should_restrict_dependency_resolution_on_request() {
  new_project
  echo 'module example.invalid/test' > "$PROJ/go.mod"
  echo '[package]' > "$PROJ/Cargo.toml"
  stub "$BIN/cargo" 0
  stub "$BIN/go" 0
  cat > "$BIN/go" <<'STUB'
#!/bin/sh
[ "$GOTOOLCHAIN" = local ] && [ "$GOPROXY" = off ] && [ "$GONOPROXY" = none ] || exit 7
STUB
  for script in go rust; do
    run_hook "PLAYBOOK_OFFLINE=1; . \"$ROOT/examples/hooks/$script-verify.sh\"" '{}'
    expect_status 0
  done
  expect_called "cargo [test] [--frozen]"
}

for name in FORMAT AUDIT STOP SESSION PRE; do
  [ -n "${!name}" ] || { echo "could not find the $name hook in $SETTINGS" >&2; exit 1; }
done

for test_function in $(declare -F | awk '{print $3}' | grep '^should_'); do
  t "$test_function"
done

echo
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
