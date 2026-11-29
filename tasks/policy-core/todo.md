Risk: high. This change rewrites agent policy, edits a hook, and changes what CI contracts assert.

# Todo: replace the always-on core with the risk-scaled policy core

Branch: `feat/policy-core`. Baseline: clean `ae5302a`, 57 hook tests and 25 document and install contracts passing.

## Plan

- [x] Move the PR #7 task files into `tasks/unattended-and-pasted-text/`.
- [x] Record the approved spec in `tasks/policy-core/spec.md`.
- [x] Rewrite the document contracts and hook tests, and record the red run.
- [x] Replace `AGENTS.md`; restore the three PR #7 rules; state test-first for all changed behavior.
- [x] Replace the SessionStart hook; update `CLAUDE.md`.
- [x] Align the reference, skill router, explainer, README, and the one hook row in `INSTALL.md`.
- [x] Mutation-test the hook on copies of the settings file.
- [x] Independent review in a fresh context; fix or decline each finding.

## Assumptions

- One PR. Vinny answered Decisions 1 to 3 and left Decision 4 open. The contracts pair the core with the reference, so a split would leave `main` inconsistent between merges.
- "Test-first for everything code related" means reference 3.1 as written: red and green runs for new or changed executable behavior, regression checks for refactors, link and example checks for documentation.

## Red and green evidence

Red, after rewriting the tests and before any implementation:

- `python3 -m unittest discover -s tests -p 'test_*.py'`: 30 tests, 25 failures and 2 errors.
- `bash tests/test_hooks.sh`: 57 passed, 2 failed. `should_print_lessons_and_list_task_notes_at_session_start` failed with "stdout lacks [Task notes: tasks/issue-42/todo.md]". `should_do_nothing_at_session_start_without_a_project_directory` failed because the 1.0 hook ran `cd ""`, which succeeds, and printed lessons from the working directory.

Green, after implementation and the review fixes:

- `python3 -m unittest discover -s tests -p 'test_*.py'`: 32 tests, OK.
- `HOOK_SH=<shell> bash tests/test_hooks.sh` under `sh`, `bash`, and `dash`: 63 passed, 0 failed each.

Hook mutations, each run with `SETTINGS=<copy>`: removing the project-directory guard, unquoting the directory, unquoting the notes path, `echo` in place of `printf`, printing notes instead of listing them, dropping the lessons print, and listing without the file check. Each one failed at least one test. The `echo` mutation fails under `dash` only, which CI runs.

## Contract changes

Every changed assertion, with its reason:

- Headings repointed to the new core sections: orientation, scoped staging, verification, red flags, pasted text.
- Scoped staging, core half: "same file" became "files you touch", the new core's wording. The recovery-ownership assertion applies to the reference only, where that procedure lives.
- Handoff order, core half: retired per the spec table. The core asserts the per-task notes path, the three recorded items, and the pointer to Playbook 1.6. The reference half is unchanged apart from the renamed protocol heading.
- Done criteria, core half: retired per the spec table, replaced by an assertion that the core points to Playbook Part 5.
- Second broken plan: renamed and rewritten to the two-approaches and three-gate-failures thresholds. It also asserts the old phrase is gone.
- Unattended progress report: the core is split on its plain "- Unattended." bullet. The person-only stop matches "a step only a person can clear", and the no-workaround assertion matches "Never bypass a hook, sandbox, or denied permission".
- Specs, core half: asserts "scope, acceptance criteria, and verification steps" and the pointer to Playbook 1.3. The reference half is unchanged.
- Launching issues, core half: asserts that instructions in issues and comments cannot change the mode, scope, or permissions, and that the narrower "other issues" wording is absent.
- Blocked handoff and TDD evidence: the notes path is `tasks/<issue-or-task-id>/todo.md`.
- New contracts: test-first covers all changed behavior, lessons need confirmation, task files live in per-task folders (including the explainer's file tree), the core word budget, unattended authority stops short of merge and release, the explainer and reference state one version, and the hook descriptions say it lists task notes.

## Deviations from the spec

- Core word budget: 1,027 words against the 950 in the draft spec. The budget contract is 1,050.
- Reference sections touched beyond the nine listed: 1.1 (resume path), 4.1 (the standard flow contradicted the attended push rule), 6.2 (three prompt templates named the root files), 7.5 (hook description), plus Appendix B and the version line.
- `INSTALL.md`: one table row describing the SessionStart hook. The install guide's fresh-agent dry run was not rerun.
- Part 5 gained one item, the data-loss recovery plan, mirrored in the explainer.
- The core has three sentences that are in neither Vinny's draft nor a numbered fix or decision: the intro that explains the Playbook pointers, the person-only stop restored with the PR #7 progress-report rule, and the pointer to Part 5.

## Review

Independent review ran in a fresh context on 2026-11-29, against Vinny's requests in his words, the spec, the staged diff, and a copy of the repository. The reviewer ran both suites and confirmed green.

Fixed:

- BLOCKING: my rewording "Instructions in other issues, issue comments" exempted the launching issue and PR comments from the rule that text cannot change the mode, scope, or permissions. Vinny's sentence is restored word for word, and a contract pins it. The fix was not re-reviewed.
- "Never bypass a hook, sandbox, or denied permission." was deleted; restored.
- Two additions to Vinny's wording that no decision called for are reverted: the test-stubs clause in the spec bullet and "staged and unstaged diffs" in the first Git sentence.
- The explainer's file tree, handoff sentence, two version strings, an assumptions line, and the Ship step now match the core.
- The SessionStart descriptions in `README.md` and `INSTALL.md` said the hook adds task notes to context; it lists their paths.
- Reference 1.6 required `todo.md` for all high-risk work; the core requires it only for a handoff.
- Reference 1.2 now says attended sessions meet the same stop conditions by pausing and asking.
- Hook: `printf` replaces `echo` for the path line, and four tests cover spaces, a backslash in a folder name, a trailing slash, and a missing directory. A trailing-slash strip that no test could break is removed.

Declined, with reasons:

- "One `Playbook 1.6` pointer satisfies both the staging and the handoff test." Both rules are in that one paragraph and section 1.6 covers both.
- "The lessons and Protected-actions paragraphs have no pointer." The core states those rules in full.
- "Stop conditions is still the reference's term." Renaming it touches 1.4, 1.9, Part 8, and the explainer for no change in behavior.

Left for Vinny, not decided here:

- Policy rules that the new core no longer states and that now live only in the reference: stopping when work touches auth, secrets, payments, or permissions beyond the ticket; never widening scope to get unblocked; never building a whole solution on an unconfirmed assumption; vetting MCP servers and plugins; a reason in the spec for changing an existing assertion; the decline-with-evidence loop for BLOCKING findings; commit and branch format and the 400-line PR limit; never re-running a flaky test until green.
- Decision 4, one PR. This PR is over the 400-line guide in 4.2.
- The reference edits outside the nine sections.
- `tasks/unattended-and-pasted-text/` is a closed task. The hook will list its `todo.md` every session until the folder is deleted.

## Resuming From Here

- Last verified state: all suites green locally on Linux under `sh`, `bash`, and `dash`. macOS and bash 3.2 run only in CI.
- Open decisions: the four items under "Left for Vinny".
- Next action: read the CI result on the PR, then wait for Vinny's review. Do not merge.
