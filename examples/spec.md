# Spec: add idempotency keys to POST /v1/charges

Status: approved on 2026-12-01.
Risk: high (touches payments public API and persisted schema).

## Goal

Prevent duplicate payment charges on client retries by requiring and enforcing an `Idempotency-Key` header on `POST /v1/charges`.

## Inputs / Outputs

- Request header: `Idempotency-Key` (UUID v4 or opaque string, 1 to 128 ASCII chars).
- First request with key K and payload P: processes charge, stores `(key, request_hash, status_code, response_body, created_at)` in `idempotency_keys`, returns `201 Created`.
- Replay with key K and identical payload P within 24 hours: returns stored `(status_code, response_body)` without calling the payment gateway.
- Replay with key K and different payload P2: returns `409 Conflict` with typed error `idempotency_key_reused_with_different_payload`.
- Missing or malformed header: returns `400 Bad Request`.

## Constraints

- Lookup and lock must execute inside a single database transaction to avoid race conditions under concurrent retries.
- Keys expire after 24 hours via existing nightly retention job; no new background daemon.
- No new runtime dependencies.

## Edge Cases

- Concurrent duplicate requests arriving before the first finishes: second request blocks on row lock or receives `409` retryable conflict.
- Gateway returns 5xx: do not cache 5xx responses so the client can safely retry with the same key.
- Payload JSON key order differs but semantic fields match: canonicalize JSON before hashing.

## Out of Scope

- Idempotency on `POST /v1/refunds` (tracked in #418).
- Changing webhook delivery payloads.

## Data-Loss Recovery

- Additive migration only (`CREATE TABLE idempotency_keys`); no existing rows modified.
- Rollback: deploy previous app image first, then drop unused `idempotency_keys` table only after confirming zero reads.

## Acceptance Criteria

1. Missing or >128-char `Idempotency-Key` returns `400`.
2. Identical retry returns the original `201` body and invokes the gateway exactly once.
3. Same key with altered amount returns `409` and does not invoke the gateway.
4. Migration applies cleanly on a disposable copy of production schema and rolls back cleanly.

## Test Stubs

- `should_return_400_when_idempotency_key_missing_or_too_long`
- `should_replay_cached_charge_when_same_key_and_payload_retried`
- `should_return_409_when_same_key_reused_with_different_payload`
- `should_not_cache_5xx_gateway_failures`
