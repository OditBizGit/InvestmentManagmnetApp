---
name: postgresql-development
description: Design or review PostgreSQL schema, SQL migrations, indexes and queries.
---

# Postgresql Development

Use DbUp ordered immutable versioned SQL files; explicit migrator role, runtime role without DDL, journal and deployment lock; test clean install, upgrade and failure recovery. Add COMMENT ON database/objects/columns as supported and source comments. Use constraints, foreign keys, per-user scoped keys, exact NUMERIC with documented scale and currency, TIMESTAMPTZ, client UUIDs and versions. Use functions/procedures/views/triggers/extensions only with justification; qualify names and harden SECURITY DEFINER search_path, revoke public execute when appropriate. Parameterized queries, bounded transactions, deterministic locking order and retry only safe/idempotent operations on serialization/deadlock. Explain indexes using representative EXPLAIN (ANALYZE, BUFFERS) in disposable test DB; never run mutating explain on production. Test constraints, concurrent writes, isolation, backup/restore and query plans.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
