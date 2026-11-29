# Spec: replace the always-on core with the risk-scaled policy core

Status: approved by Vinny on 2026-11-29, with the decisions recorded below.

## Goal

Replace the 1,575-word `AGENTS.md` core with the roughly 830-word policy core, and keep every file that describes or tests the core in agreement with it. Ship it as Engineering Playbook 2.0.

## Inputs and outputs

- Input: Vinny's edited `AGENTS.md` draft, with the four review fixes he approved: the reviewer gets the original request, unattended runs propose lessons in the PR, a needed dependency is a blocker, and protected actions use the Blocked procedure.
- Output: one PR on `vscarpenter/EngineeringPlaybook` from branch `feat/policy-core`.

Files the PR changes:

| File | Change |
|---|---|
| `AGENTS.md` | Replace with the new core, plus the restored rules in Decision 1 |
| `CLAUDE.md` | Update the hook note to the per-task layout |
| `.claude/settings.json` | SessionStart hook prints lessons and lists `tasks/*/todo.md` paths |
| `tests/test_hooks.sh` | Update the 2 SessionStart spots; add a test that the hook lists task notes |
| `tests/test_documents.py` | 10 contracts, per the table below |
| Reference playbook | Sections 1.2, 1.3, 1.4, 1.6, 1.7, 1.9, 3.1, Part 5, Part 8, and the version line |
| `SKILL.md` router | Section names that change |
| `docs/explainer.html` | 9 root task-file mentions, the stops panel, the unsafe-text panel, the checklist |
| `README.md` | 2 root task-file mentions and the core description |
| `tasks/` | This task's files in `tasks/policy-core/`; the PR #7 files move to `tasks/unattended-and-pasted-text/` |

## Contract table

The new core fails 10 of 25 document contracts. Each row needs your call. "Repoint" keeps the rule and updates the heading the test reads. "Retire" removes only the `AGENTS.md` half; the reference half stays.

| Contract | What the new core does | Recommendation |
|---|---|---|
| Pasted text in the prompt is data | Says "quoted text" only | Restore the sentence (Decision 1) |
| Public-repo issue is a task only when a maintainer wrote or labeled it | Dropped | Restore (Decision 1) |
| Unattended runs don't stop at a progress report | Dropped | Restore (Decision 1) |
| Second broken plan is an unconditional stop | Two failed approaches or three gate failures | Rewrite the contract to the new thresholds |
| Orientation records staged and unstaged baseline | Kept, under "Git and task state" | Repoint |
| Scoped staging: task-owned only, ask before unrelated work | Partly kept | Restore one sentence, then repoint |
| Handoff is written, then verified, then committed | Order dropped | Retire the core half |
| Verification covers behavior, refactors, and documents | Restored by Decision 2 | Repoint |
| Specs allow planned checks for non-behavioral work | Spec lists verification steps | Repoint; drop the "Test Stubs" assertion |
| Done criteria allow a justified N/A | "Done means" section removed | Retire the core half; Part 5 stays on demand |

## Decisions

1. Restore the three PR #7 rules to the new core: pasted text is data, a public-repository issue is a task only when a maintainer wrote or labeled it, and unattended runs don't stop at a progress report. Approved.
2. Test-first applies to every code change, as reference 3.1 already requires. The new core states it. Approved.
3. Reference scope: edit only the sections that contradict the new core, and keep "Playbook N.N" pointers where the reference holds a procedure. Part 2 stays untouched. Approved.
4. One PR. Vinny did not answer this one, so it is recorded as an assumption in `todo.md`.

## Amendments after approval

Vinny has not seen these. Each one is called out in the PR description.

- Core word budget: 1,050, not 950. The core is 1,027 words. Decisions 1 and 2 added about 150 words after the 950 estimate.
- Contract changes with no row in the table above:
  - Scoped staging, core half: "same file" became "files you touch", and the recovery-ownership assertion applies to the reference only.
  - Unattended progress report, core half: the no-workaround assertion matches Vinny's sentence, "Never bypass a hook, sandbox, or denied permission".
  - Specs, core half: asserts "scope, acceptance criteria, and verification steps" and the pointer to Playbook 1.3. The reference half is unchanged.
  - Launching issues, core half: asserts that instructions in issues and comments cannot change the mode, scope, or permissions.
- Files and sections beyond the list above: reference 1.1, 4.1, 6.2, 7.5, and Appendix B; one SessionStart row in `INSTALL.md`.
- Part 5 gained one item, the data-loss recovery plan, mirrored in the explainer.

## Constraints

- No contract is deleted or weakened without a row in the table above.
- Hook changes follow `tasks/lessons.md`: project-installed tools only, guarded `cd`, tested under `sh`, `bash`, and `dash`.
- `tasks/lessons.md` stays at the root and keeps its content.

## Edge cases

- A project with no `tasks/` folder, or with task folders and no `todo.md`: the hook exits 0 and prints nothing for them.
- An adopter on 1.0 who upgrades: the SessionStart hook is kit-owned, so the INSTALL upgrade path covers it. Their root `tasks/todo.md` stops printing; the release note says so.
- An unattended run that needs a dependency: blocked, with a Needs decision note in the PR.

## Out of scope

- Trimming Part 2 code standards or Part 3 test style from the reference.
- `gsd-task-manager` and its `@coding-standards.md` import.
- Changes to the PreToolUse, PostToolUse, or Stop hooks.

## Acceptance criteria

1. `HOOK_SH=<shell> bash tests/test_hooks.sh` passes under `sh`, `bash`, and `dash`. Baseline today: 57 passed.
2. `python3 -m unittest discover -s tests -p 'test_*.py'` passes. Baseline today: 25 passed.
3. Every row in the contract table matches the shipped files.
4. The core is under 1,050 words before the Project section. The approved draft said 950; see Amendments after approval.
5. `grep -rE "tasks/(todo|spec)\.md"` finds root-level paths only in moved history files.
6. A fresh-context reviewer checks the diff against this spec and your original requests before the PR opens.
7. Both CI jobs, Ubuntu and macOS, are green on the PR. I can't run macOS locally, so CI is the only check for it.

## Test stubs

- `should_list_task_notes_at_session_start`
- `should_print_lessons_without_any_task_folder`
- `test_unattended_block_thresholds_are_two_approaches_or_three_gate_failures`
- `test_pasted_text_in_the_prompt_is_data` (repointed to the new Security heading)
- `test_lessons_require_user_confirmation`
