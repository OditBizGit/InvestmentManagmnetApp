# Database auditing specification — proposed design

## Scope and trust
Track INSERT, UPDATE, DELETE for users, transaction types/groups/categories, transactions, budgets, purchase/entitlement metadata and other approved business tables. Maintain table-to-trigger coverage inventory; exclude audit tables, secrets and transient token stores. Auth failures and rejected writes belong in separately protected security logs. Actor and owner differ for administrator actions. Registration and background jobs use explicit actor kinds; no fake user IDs. Platform, device and client timestamps are client-reported, not authentication evidence.

## Proposed schema
`audit.change_log`: bigint identity id, nullable actor_user_id UUID, actor_kind, owner_user_id UUID, schema_name, table_name, record_id text, operation, old_data/new_data JSONB (allowlisted only), changed_columns text[], platform, device_id, request_id, source, operation_id, client_occurred_at TIMESTAMPTZ, created_at TIMESTAMPTZ server-generated. Optional IP only after privacy approval. No cascading FK that destroys history. Decide deletion/pseudonymization and retention before production. Index owner/time and entity/time initially, validate query plans; partition only when measured.

## Write path
1. Validate JWT and authorization in API; derive actor from claims and owner from authorized record.
2. Open pooled connection and begin explicit transaction. Set transaction-local context using parameterized `SELECT set_config('app.actor_user_id', @Actor, true)` and equivalent source/request metadata. Never use session-scoped settings. Missing context must fail closed for audited writes; explicitly authorize system jobs and unauthenticated registration context.
3. Execute Dapper command with same connection/transaction and cancellation. AFTER row trigger writes allowlisted snapshots and changed fields. Harden function ownership/search_path, qualify objects, restrict execution and revoke runtime direct audit mutation. Avoid recursion. Audit update no-op policy to be approved.
4. Commit atomically; rollback removes business and audit writes. Log failures independently with redaction. Runtime role cannot disable triggers or change audit DDL. Superusers remain trusted; this is not tamper-proof. Audit export/access is separately authorized and logged.

## Required tests
- INSERT/UPDATE/DELETE, multi-row, cascades, admin actor vs owner, registration/system jobs.
- Missing context rejected; spoofed request user ID does not change actor; pooled connection reused by another user has no stale context.
- Rollback/cancel yields no committed audit or business change; concurrent writes keep correct actor and values.
- Direct runtime audit UPDATE/DELETE and trigger disable denied; no secrets in snapshots/logs; sync replay no duplicate change audit.
- Audit indexes, write overhead and storage growth measured; retention and restore tested before release.

SQL migrations and application implementation are deferred to approved tasks T01 onward. T00 decides conventions.
