Risk: high. Modifies payment endpoint and adds a persisted table (`idempotency_keys`).

# Todo: add idempotency keys to POST /v1/charges

Branch: `feat/charge-idempotency`. Baseline: clean `a1b2c3d`, 142 tests passing.
Spec: `examples/spec.md`.

## Plan

- [x] Add migration `db/migrations/0042_idempotency_keys.sql` and test on disposable DB copy.
- [x] Implement header validation and payload canonicalization (red/green).
- [x] Implement transactional replay/conflict guard in `ChargeService` (red/green).
- [x] Run full test suite, typecheck, and independent read-only review.

## Assumptions

- Canonical JSON sorts object keys lexicographically using standard library serializer.

## Red and green evidence

- Red: `npm test -- charges.idempotency.test.ts` failed 4 of 4 (`expected 400 got 201`, `gateway called 2 times expected 1`).
- Green: `npm test -- charges.idempotency.test.ts` passed 4 of 4; full suite `npm test` passed 146 of 146; `tsc --noEmit` exit 0.
- Migration dry run: applied `0042_idempotency_keys.sql` on disposable Postgres snapshot; row counts on `charges` unchanged.

## Review

- Independent review via `code-reviewer` subagent: 0 BLOCKING, 1 IMPORTANT (missing index on `created_at` for nightly cleanup), 1 NIT (extract constant `MAX_KEY_LENGTH = 128`).
- Both fixed in commit `e4f5a6b`; full suite re-verified green (146 passed).

## Resuming From Here

- Last verified state: commit `e4f5a6b` on `feat/charge-idempotency`, 146/146 tests green, typecheck green.
- Open decisions: none (human confirmation of migration recovery plan required before merge).
- Next action: await maintainer review on PR #420; delete task folder on merge.
