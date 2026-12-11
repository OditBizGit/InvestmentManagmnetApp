---
name: offline-synchronization
description: Implement or review Drift offline storage, sync, conflict handling and restore.
---

# Offline Synchronization

Drift primary per-account storage, local write and outbox/audit atomic, UUID operation and record IDs, versions, tombstones, server change cursor. Do not mark synced until durable acknowledgement; retry with idempotency scoped to user, reject mismatched payload reuse, handle partial failures and restart. Server validates entitlement, ownership and canonical values, detects stale versions and returns explicit conflict; no silent financial overwrite. Trial expiry does not remove local records. Paid upgrade uploads history; paid restore pulls incremental pages, isolate account caches and prevent cross-account data. Web persistence limitations and storage eviction disclosed. Test offline restart, clock skew, duplicates, conflict, deletion, interrupted batches, entitlement expiry and account switch. Read offline audit spec.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
