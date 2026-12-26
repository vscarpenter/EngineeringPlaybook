# Sourced by verification, audit and scan handlers after entering the project.
# Reserve space for the stage summary within the 8192-byte feedback budget.
# FD 3 carries only the tool status. jq slurps a bounded tail after EOF,
# so the status arrives before the filtered text even on shells without pipefail.
# Keep JSON ASCII inside command substitution. Dash in the C locale can
# corrupt non-ASCII bytes there. Decode only at the final output boundary.
playbook_capture() {
  playbook_feedback=$(
    {
      {
        rc=0
        "$@" 3>&- 2>&1 || rc=$?
        printf '%s\n' "$rc" >&3
      } | tail -c 8192 | jq -aRs '
        # Discard a possibly partial record before filtering sensitive fields.
        (utf8bytelength >= 8192) as $cut
        | split("\n")
        | if $cut then .[1:] else . end
        | if .[-1] == "" then .[:-1] else . end
        | map(gsub("\u001b\\[[0-9;]*[A-Za-z]"; "")
              | gsub("[\u0000-\u001f\u007f-\u009f]"; ""))
        # A bounded tail can contain just one end of a multiline key.
        # Check the whole buffer before selecting its last 30 lines.
        | if any(.[]; test("-----+(BEGIN|END) [^-]*PRIVATE KEY"; "i"))
          then ["[redacted]"]
          else .[-30:]
            | map(if test("authorization|bearer |password|secret|token|api[-_ ]?key|private key|cookie|_auth|://[^\\s/]+@|^[A-Za-z0-9+/]{48,}={0,2}$"; "i")
                  then "[redacted]" else . end)
          end
        | reduce reverse[] as $line ("";
            if ($line | utf8bytelength) + utf8bytelength < 7800
            then $line + "\n" + . else . end)'
    } 3>&1
  ) || playbook_feedback=1
  playbook_status=${playbook_feedback%%'
'*}
  case "$playbook_feedback" in
    *'
'*) playbook_feedback=${playbook_feedback#*'
'} ;;
    *) playbook_feedback='' ;;
  esac
  [ "$playbook_status" = 0 ]
}

playbook_report() {
  if [ -n "$playbook_feedback" ]; then
    printf '%s\n' "$playbook_feedback" | jq -rj . >&2
  fi
}

playbook_check() {
  playbook_stage=$1
  shift
  playbook_capture "$@" && return 0
  playbook_report
  echo "$playbook_stage Resolve within scope or report pending (AGENTS.md, Verification and review)." >&2
  exit 2
}
