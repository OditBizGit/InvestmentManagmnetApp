---
name: dotnet-development
description: Implement or review .NET 10 controllers, DTOs, Dapper, Npgsql and API behavior.
---

# Dotnet Development

Use controller-based feature folders, built-in DI, explicit request/response DTOs, async APIs. Singleton NpgsqlDataSource with scoped/short-lived pooled connections; no shared mutable connection. Pass request CancellationToken into OpenConnectionAsync and Dapper CommandDefinition; ensure transaction cleanup with bounded independent cancellation for rollback, never report success before commit. Parameterize values and allowlist dynamic identifiers. Map SQLSTATE 23505/23503 to 409, 23514 to 422, validation 400, auth 401/403, missing 404, unavailable 503, unexpected 500; safe text/plain errors across middleware and model validation. Document actual response content types in OpenAPI. Protect Swagger UI and document in release. Structured redacted logs, correlation, no secrets, no raw database error leakage. Test cancellation, rollback, timeout, pool reuse, ownership and contract consistency.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
