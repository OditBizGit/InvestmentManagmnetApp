---
name: testing
description: Design and run unit, widget, integration, contract, database and end-to-end tests.
---

# Testing

Derive tests from task acceptance criteria, include happy path, invalid input, authorization, cross-user isolation, cancellation, failure and concurrency when relevant. Use synthetic fixtures, disposable PostgreSQL with same major version/extensions, Flutter fake repositories plus integration tests, .NET WebApplicationFactory and real database tests. Assert observable behavior not implementation details; deterministic time and cleanup. Test migrations fresh/upgrade. Run formatting, analysis, builds and tests; report commands, actual counts, exit codes, skipped/platform gaps and failures. Never fabricate evidence, disable checks or loosen assertions to pass. Use docs/DEFINITION_OF_DONE.md and docs/TEST_EVIDENCE.md.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
