# Handoff for retrying POST /v1/charges

Status: pending owner confirmation. This [worked example](spec.md) reports only the synthetic fixture results.

## Plan

- [x] Exercise validation, replay, interruption, concurrency and expiry.
- [x] Rehearse recovery on a disposable ledger.
- [ ] Confirm the production recovery assumptions with the owner.

## Assumptions

Provider lookup is authoritative when available. Unknown outcomes remain pending. The fixture simulates one endpoint and a stable local clock.

## Red and Green evidence

Run `python3 -B -m unittest discover -s tests -p test_charges.py`. An unconditional submission initially repeated charges on replay and failed the expiry checks. The reservation fixture passed the behavioral checks. The index rehearsal does not establish safety on a production database.

| ID | Status | Evidence or next action |
|---|---|---|
| P1 | Observed | Invalid inputs made zero calls. Two accounts received different receipts |
| P2 | Observed | Reordered fields replayed 201. A new amount returned 409. Total calls stayed at one |
| P3 | Observed | Duplicate returned 202 while the first call completed with 201 |
| P4 | Observed | Lost reply, simulated 5xx and crash each recovered the original receipt |
| P5 | Observed | Pending survived cleanup and retry. One provider call |
| P6 | Observed | At 24 hours both cleanup schedules rejected the key |
| P7 | Observed | Before, during and after the index change, both readers preserved the confirmed and pending rows. Replay left one accepted operation totaling 40 and two provider calls |
| P8 | Pending | The owner must confirm lookup guarantees, retention and the write-pause procedure |

## Review

The model covers the state transitions only. Check the real provider contract, migration and access controls separately.

## Resuming From Here

The synthetic ledger checks pass. Recovery confirmation is open. Record the owner's decision and the results of a representative migration rehearsal before considering production work ready.
