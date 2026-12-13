---
name: qspec
description: Draft a high-risk specification at tasks/<issue-or-task-id>/spec.md before implementation (Playbook 1.3). Use when starting high-risk or data-loss work that needs explicit scope, anti-goals, acceptance criteria, and verification steps.
---

# Quick Spec (`/qspec`)

Create `tasks/<issue-or-task-id>/spec.md` before editing code, following Playbook 1.3 (`references/engineering-playbook.md` in the `engineering-playbook` skill).

## Required sections

1. **Goal**: one sentence stating what this change does and why.
2. **Inputs / Outputs**: contracts, file changes, schemas, or API shapes.
3. **Constraints**: performance, security, compatibility, and dependency limits.
4. **Edge Cases**: empty inputs, nulls, concurrency, partial failures, and rollback paths.
5. **Out of Scope**: explicit anti-goals to prevent scope creep.
6. **Data-Loss Recovery** (when applicable): affected records, failure detection, irreversible steps, and human-confirmed recovery steps.
7. **Acceptance Criteria & Verification Steps**: checkable statements paired with draft test names (for executable behavior) or explicit checks (for refactors and documentation).

## Gotchas

- Read existing code and `git status` first (Playbook 1.1) before proposing contracts.
- In attended mode, wait for explicit approval before implementing. In unattended mode, commit the proposed spec first and include it in the PR.
- If scope shifts during implementation, update the spec before the code.
