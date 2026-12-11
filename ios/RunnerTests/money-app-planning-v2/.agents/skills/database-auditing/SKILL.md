---
name: database-auditing
description: Implement or review database and offline auditing, actor context and audit integrity.
---

# Database Auditing

Read docs/AUDITING.md and docs/OFFLINE_AUDITING.md. Use row triggers on explicitly registered business tables. Set trusted actor, request and source with set_config(..., true) in the SAME explicit transaction and connection as writes; platform/device/client time are untrusted labels. Fail closed for missing required context, define explicit system actor for jobs and registration; do not trust body userId. Audit allowlisted safe fields only, redact secrets including password hashes and refresh tokens. Use append-only grants, separate owner, hardened trigger function, no audit recursion. Commit audit with business write; rollback removes both. Never imply audit is tamper-proof against DB superuser. Test direct unauthorized writes, pool reuse across users, concurrent writes, rollback, cascades, multi-row writes, sync replay and absence of secrets. Maintain audit coverage inventory and retention decision.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
