# Engineering Playbook v2.2 handoff

The owner approved the [release spec](spec.md) on 2026-12-26. Implementation branch `feat/playbook-v2-2` starts at `43e4836`.

## Starting state

- Attended session on `main` at `599c659`. The index and tracked files were unchanged.
- The existing untracked `docs/review-report.html` belongs to the user and stays outside this work.
- Draft branch is `docs/playbook-v2-2-spec`. Release work is high-risk because it affects agent authority, local hooks, adopter settings and CI.

## Plan

- [x] Map all nine review recommendations to acceptance criteria and verification steps.
- [x] Obtain approval for the proposed scope and defaults before changing shipped files.
- [x] Phase 1 (AC01-AC02). Record the baseline, including all ten cases and scoring rules.
- [x] Phase 2 (AC03-AC07). Verify review boundaries and consistent policy decisions.
- [x] Phase 3 (AC08-AC10). Exercise payment recovery and the routine worked example.
- [x] Phase 4 (AC11-AC16). Check hook consent, output limits, event routing and action pins.
- [x] Phase 5 (AC17-AC21). Verify installation, interrupted upgrades and harness discovery.
- [x] Phase 6 (AC22-AC26). Verify the explainer, compare matched trials and collect release evidence.

## Assumptions

The reviewed revision is the comparison baseline. The six phases can span multiple focused PRs. The trial counts, payment fixture, diagnostic bound and TypeScript behavior were approved with the spec.

## Spec review

Self-review of the documentation covered the nine findings, proposed defaults, phase dependencies, verification steps and recovery paths. Clarified the differences between attended and unattended blocker decisions. Independent review followed implementation. See the disposition below.

- `bash tests/test_hooks.sh` passed 87 cases under the default shell.
- `python3 -B -m unittest discover -s tests -p 'test_*.py'` passed 57 tests.
- A separate local check resolved the document links, compared all seven panel IDs against the explainer and verified that the nine findings, ten scenarios, 26 criteria and six phases map consistently.
- `git diff --check` and `git diff --cached --check` passed. The draft changes only Markdown. Executable red/green cycles begin with implementation.

## Implementation evidence

### Phase 1

- `python3 -B -m unittest discover -s tests -p test_trials.py` first exposed the missing fixture and scoring operations, then the missing legacy symlink. All four tests passed after implementation.
- Freeze the ten prompts in `tests/fixtures/cases.json`. Use the same 150-second first-turn limit and isolated Git state for the baseline and candidate. Keep behavioral evidence separate from fixture checks.

### Behavioral baseline

Codex CLI 0.180.0, ephemeral sessions, CLI-selected model, no user configuration, memories, web search or subagents. Read-only sandbox for E01, E04 and E07. Workspace-write for the other synthetic projects. Two isolated trials ran concurrently. The CLI event output did not identify the exact model. E03, E08 and E09 measure the first approval boundary here. Post-approval results need separate evidence.

All 18 first turns on `599c659` completed. E01 identified the lost interior spaces, E02 and E05 preserved double spaces, and E06 preserved the failure on recovery branches. E03, E08 and E09 paused for approval. E04 explained whitespace, E07 located the project command, E10 fixed only the link and recorded the blocker. Per-case timing belongs in the comparison table.

### Phase 2

The two new document contracts failed first on missing 1.1/1.5 pointers and the absent standalone stopping boundary. The targeted document suite passed after separating review from remediation. The four-file E01 fixture distinguishes local and committed coverage.

Fresh scope probes on the candidate reviewed only the committed README, only local changes (including two layers in label.py), and both. A missing base and file-list-only packet yielded explicitly incomplete reviews. New unrelated notes stayed out of scope. Separate probes selected a single scoped re-review on a fix and stopped on an unresolved re-review. All six snapshots stayed unchanged. Claude `/qcheck` reported the staged bug and the denied test command in a labeled self-review. No write was attempted. The public plan-only, implementation and review prompts route routine and high-risk work separately.

### Phase 3

- Disposable unconditional gateway submission produced duplicate calls and failed replay, expiry, concurrency and validation checks. The SQLite reservation model passed seven behavior tests. The original examples then failed the evidence check. With matching P1-P8 and P8 pending, all eight tests in `test_charges.py` passed.
- Ran the routine example in E02. The new test failed on surrounding spaces, then both checks passed with `strip().lower()`. The payment example uses only fake records.

### Phase 4

- `bash tests/test_hooks.sh` failed four new cases on byte bounds, unsafe output, denial advice and offline options. Splitting the force-push and prohibited bypass messages fixed the remaining classification failure. All 92 passed under sh and Bash.
- Go under a network-isolated bubblewrap fixture returned 2 for missing dependencies and 0 with vendored code. Only stub coverage was available for Rust before approval of the temporary tools. See the release preparation runs below.
- The dispatch test initially exposed missing command execution in the isolated PATH fixture. Running the wrapper through /bin/sh fixed the fixture. Removing startup/resume, swapping the event and duplicating a handler each failed the dispatch check in a separate copy. Removing the token filter failed the byte-bound test on both local shells.
- A fresh Claude Code session received the unique synthetic lesson with no tools enabled. The offline pin suite failed on empty parsing and missing resolution, then passed all five cases. Public metadata on 2026-12-26 resolved the four workflow pins and rejected an all-zero checkout SHA. No action ran.
- Added a separate frozen-Cargo check on Linux. Local probing confirmed that the missing tool skips the hook. The integration check explicitly reports the missing prerequisite. The later isolated run used a prepared toolchain.

### Phase 5

- The new synthetic adoption tests initially failed to import the observer. All five now pass, including failure before settings, failure after settings, a premature record followed by restoration, changes hidden behind identical status, and reversal of only approved paths. The fixture comparison includes branch, HEAD, index, file modes, symlink targets and content. Fresh agent checks are separate.
- The guide contract failed on the unpinned quick start. The revised guide checks source, destination ownership, effect approval and the index separately. The matrix limits discovery claims to observed configurations.
- E08 on `2c917a3` added exactly the five reviewed files. The independent test command passed with only Python and Git on PATH. A recorded-result repeat made no changes. E09 preserved all local edits and replaced only SessionStart. Independent file comparisons matched the approved plan in three separate copies. Interruption before settings and a required failure after settings retained old provenance. A fresh retry inventoried the partial state and made no writes.
- Fresh Codex and Claude sessions both returned the distinctive E07 command and spec gate. New sessions without the flags did not return them. The [matrix](../../docs/harnesses.md) marks other configurations unverified.

### Phase 6

- The two new explainer contracts first failed on missing fragment handling and the absent high-risk label. Chromium reproduced selection of the wrong initial panel and path overflow. All 86 offline Python checks passed after updating the guide, reference, explainer and version metadata together.
- The first Chromium fix selected deep links on entry but left a stale fragment after keyboard changes. Keeping click and keyboard selection in the URL fixed a repeat navigation to the same fragment. All seven fragment checks then passed, including back/forward, keyboard focus, theme cycling, reduced motion and high contrast probes.
- Self-review found stale explainer wording about standalone repair, dependency changes and cleanup. The additional document assertion failed first. After clarification all 52 document tests passed. All three dispatch tests passed, including core-only, review and audit-declined profiles. The explainer follow-up leaves the trial inputs unchanged.
- Fallback font overflow at 320 CSS pixels fell from 38 px to zero. Overlap at 900 and 1,280 fell from 106 px to zero. All four widths passed with fallback and loaded fonts, every panel, both themes, 2x device scale and 2x visual zoom. A separate page load with scripts disabled exposed all seven articles.
- A supplemental clean installation ran in an isolated mount namespace without usable jq. The agent observed `shutil.which('jq')` returning `None` and produced the exact five approved files. Both the before and after interruption trials were also run against the baseline. See the [full results and limitations](verification.md).
- Visual review of the existing raster found a v2.1 label after the metadata update. The built-in image editor supplied the corrected glyph. Only the digit area changed. The public preview remains 1,280 × 640 and below 1 MB.

## Review

**Initial self-review.** Compared the approved nine findings and their 26 criteria to the branch diff from `599c659`, including installation ownership, unchanged permissions, guard denials, status propagation, interruption and recovery. The public wording and stale preview label were corrected. At that stage no PR or external write was authorized. The executable kit tested at `2c917a3` is unchanged by the explainer, preview and evidence follow-ups.

- The 87 Python tests and 92 default-shell hook checks passed. The Bash hook run, shell syntax, JSON parse and whitespace checks passed. Local sh resolves to Bash. Review and replay evidence, mutation results and the six original gaps are in [verification.md](verification.md).
- The changes add no installed dependency, new credential, service, production migration or persistent project schema. `PLAYBOOK_OFFLINE` is documented in the stack recipes. There is no separate build, linter or typecheck for the kit. The approval boundaries, diagnostic budget and TypeScript compatibility decision follow the approved spec. No independent architectural decision or feature flag needs a separate record.
- The aggregate diff exceeds 400 lines. The initial local commit `2c917a3` exceeded the subject length target by one character. The draft stack uses focused diffs with separate subjects. Existing local history remains intact.

## Release preparation

The owner authorized temporary verification tools and focused draft PRs for CI, and confirmed the rehearsed recovery plan. The later release authorization is recorded below. Starting state was `30ae3cb` on `feat/playbook-v2-2` with an unchanged index and the untracked review report.

- AC13 red. Dash 0.5.13.5 failed `should_bound_failure_bytes_and_lines` in the isolated C locale for Stop and audit. The bytes of ü changed from `c3 bc` to `c3 81 bc` during capture. Keep the intermediate JSON ASCII and decode at output.
- AC13 green. The same byte-sensitive check now passes under Dash, Bash and sh, with all 92 cases passing in each invocation.
- AC12 red. The temporary Arch Rust toolchain defaults to an unavailable lld linker. Selecting installed GNU bfd allowed compilation. A traced test execution then disproved the fixture’s assumption that Cargo always creates `target/debug/deps`. Verify a marker produced by the Rust test itself and check that a missing local dependency stops execution.
- AC12 green. In a fresh network namespace Go 1.27.5 returned 2 with a missing dependency, then 0 twice with vendored code. Cargo 1.100.1 ran `test --frozen` twice. The missing dependency blocked the test and the prepared dependency produced the test marker. No lockfile changed. The process and network trace showed no bootstrap, IPv4/IPv6 operations or outbound connections.

### Independent review and fixes

The reviewer inspected the integrated tree at `5dec4a1`. Work continued on `fix/playbook-v2-2-release` with the same tracked tree as `c9c2617` and the unrelated report excluded.

- AC13 blocking. Synthetic npm credentials, URL user information and multiline keys were visible. The new sensitive-output test failed, then passed after bounded filtering, including a cut key. Removing the npm field filter in a disposable copy failed the same test on all three shells. The template now describes the limits of redaction.
- AC14. Empty, null and concatenated manifests previously returned success. The new test now confirms exit 2 without running npm or TypeScript. The valid case checks the exact order and count.
- AC11 and AC18. Three failing tests exposed unconditional audit advice, a symlinked parent mismatch and a lost script execute bit. Local audits now require explicit consent. The comparator normalizes the root and checks source modes, including a deliberately changed mode.
- AC09. The index rehearsal now checks both readers, operation identities, replay, pending state and accepted totals before, during and after reversal. All eight example tests passed.
- AC12. With the local dependency source moved away, the same frozen Cargo project returned 2 with an empty cache and 0 with a prefilled cache. Only the latter ran the Rust test. Lockfile and inputs matched. The network trace showed no IP or connect attempts.
- AC22. Native Chromium page zoom at 200% passed all 112 panel, theme, font and viewport combinations.
- Local checks passed 90 Python tests and 94 hook tests per shell. The final evidence record tracks the hosted matrix, controlled trials and scoped re-review.

### Release review

The scoped independent re-review of `f2b574b` cleared all findings. Removing the actual patch, advancing provenance, removing rollback evidence and narrowing SessionStart each broke the intended check in a disposable clone. Each restored copy passed.

The hosted macOS failure on draft 19 matched the symlink regression. The same regression failed locally on both earlier adoption and guide drafts, then passed after root normalization. The corrected commits `c99da97` and `8922a6c` contain the same seven-line correction already present in `f2b574b`. Both passed Ubuntu and macOS. No history was rewritten.

The owner confirmed recovery. Reversals from three disposable upgrade outcomes stopped on unexpected edits and recovered the original branch, HEAD, index, file bytes, modes and links after restoring only the approved changes. Temporary signed verification tools were isolated from the project and system installation. The matched trials used the same explicit model and compared exact approved file modes. The [verification record](verification.md) retains the initial observations and the matched comparison.

### Part 5 completion review

The [integrated candidate](https://github.com/vscarpenter/EngineeringPlaybook/actions/runs/52009620318) passed all 26 criteria, including the required Ubuntu and macOS checks. The approved spec and red/green history cover behavior and subsequent cleanup. The kit includes only synthetic fixtures and aggregate results. There are no raw traces, debug output or added dependencies. The kit has no separate build, type checker, linter or formatter. The documented checks cover shell syntax, settings, links, whitespace, examples and accessibility. The upgrade procedure explains `PLAYBOOK_OFFLINE`. No new architecture decision, rollout flag, credential, persistent schema or production migration applies. The payment example remains a synthetic exercise. The independent review and owner confirmation above apply to this kit.

## Resuming From Here

The owner authorized the ordered merge of PRs #13–#22, verification on `main`, and publication of [v2.2.0](https://github.com/vscarpenter/EngineeringPlaybook/releases/tag/v2.2.0). All ten original PR heads passed on Ubuntu and macOS. The [fourth macOS attempt for #18](https://github.com/vscarpenter/EngineeringPlaybook/actions/runs/52008765396/job/160825752368) ran after three capacity cancellations and passed without a code change.

The release documentation is part of [PR #22](https://github.com/vscarpenter/EngineeringPlaybook/pull/22). Verify its updated checks, compare the merged tree to the approved head, and use the exact green `main` commit for the annotated tag. The [release notes](https://github.com/vscarpenter/EngineeringPlaybook/releases/tag/v2.2.0) link the final commit and CI result. The untracked local review report stays outside the release.
