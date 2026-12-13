---
name: qcheck
description: Run an independent skeptical review of a diff against the original request, spec, and verification evidence (Playbook 1.4 and 6.2). Use before requesting PR review or marking high-risk work complete.
---

# Quick Check (`/qcheck`)

Execute Playbook 1.4's independent review gate using the Playbook 6.2 review prompt.

## Procedure

1. Gather the exact inputs: the user's original request in their own words, `tasks/<issue-or-task-id>/spec.md` (if high-risk), the actual git diff (`git diff <base>...HEAD`), and recorded red/green verification output. Do not pass an author-written summary in place of the request.
2. Delegate to the read-only `code-reviewer` subagent (`.claude/agents/code-reviewer.md`) in a fresh context. If no subagent is available, perform a separate read-only pass and label it `self-review`.
3. Evaluate every `BLOCKING`, `IMPORTANT`, and `NIT` finding against the code. Fix valid findings and rerun affected suites.
4. Re-review fixes to `BLOCKING` findings scoped to the fix diff. Declining any `BLOCKING` finding requires concrete evidence (test or reproduction) proving the failure cannot occur.
5. Record all resolved and declined findings in the PR description and in `tasks/<issue-or-task-id>/todo.md` when present.

## Gotchas

- A reviewer with shell write access is not read-only; supply the diff directly and restrict tools to `Read, Grep, Glob`.
- An unfixed or unrefuted `BLOCKING` finding is a hard stop condition in unattended mode (Playbook 1.2).
