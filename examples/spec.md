# Spec for retrying POST /v1/charges

Illustrative high-risk payment and persistence change. This example assumes an authenticated account and a gateway that can look up the original operation. Never send real payment data to the fixture.

## Goal

A retry can recover a charge receipt after an interrupted response without submitting a second charge.

## Inputs and outputs

Accept an `Idempotency-Key` of 1 to 128 printable ASCII characters. Identify a reservation by account, endpoint and key. Compare normalized request fields, including amount and currency. The fixture compares sorted JSON for simple string and integer inputs.

1. Atomically reserve a unique identity with its payload fingerprint and stable operation ID. Commit before the gateway call. Use the same provider key where supported.
2. The winner submits once. On confirmation store the receipt, completion time and response, then return 201. Concurrent duplicates return 202 pending until confirmation. Changed payloads return 409.
3. A timeout, ambiguous 5xx or crash may follow successful submission. Reconcile against the original provider operation. While uncertain, return 202 and escalate unresolved cases to an operator. Never resubmit merely because an error occurred.
4. Replay the confirmed 201 for 24 hours from completion. At the boundary return 409 expired. A new operation requires a fresh key. Retire payload and receipt data independently of the expiry check. Retain the minimal key record for the fixture lifetime. Never expire unresolved operations on this clock.

## Constraints and edge cases

Recheck account authorization on every request. A database transaction cannot settle a remote outcome. Keep locks out of gateway calls. Handle delayed cleanup, separate accounts, reordered JSON and restart after acceptance.

## Out of Scope

Refunds, live integrations, real authentication, production retention policy and distributed deployment.

## Data-loss recovery

Compare reservation identities, pending operations, charge totals and replay responses before and after the change. Pause writes before reverting to a version that cannot honor reservations. Keep the ledger, restore compatible readers, reconcile and verify replay before resuming. Confirm recovery with the owner before recommending merge. The fixture rehearses adding and removing a retention index while preserving the ledger.

## Acceptance Criteria

Run `python3 -B -m unittest discover -s tests -p test_charges.py` in the kit. The [tests](../tests/test_charges.py) use a [local model](../tests/charge_fixture.py).

| ID | Check | Expected result |
|---|---|---|
| P1 | `test_charge_key_validation_and_scope` | Missing, invalid or oversized keys return 400. Accounts never share receipts |
| P2 | `test_replay_and_payload_conflict` | Equivalent retries return the same 201. Changed amount returns 409 without submission |
| P3 | `test_concurrent_reservations` | One winner and one pending duplicate |
| P4 | `test_accepted_charge_lost_response_then_restart` | Only one accepted charge per operation across a restart |
| P5 | `test_unknown_outcome_stays_pending` | No new submission even after the normal replay window |
| P6 | `test_replay_boundary_is_independent_of_cleanup` | Replay immediately before expiry and reject at and after it |
| P7 | `test_rollback_preserves_pending_and_replay_records` | Retention index change and rollback preserve records and behavior |
| P8 | Owner review of recovery assumptions | Explicit confirmation recorded before recommending merge |
