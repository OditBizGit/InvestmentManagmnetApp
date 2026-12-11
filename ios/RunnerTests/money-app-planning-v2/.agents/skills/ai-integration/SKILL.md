---
name: ai-integration
description: Implement or review OpenRouter AI chat, typed financial tools, MCP/RAG and quotas.
---

# Ai Integration

OpenRouter key server only. Authenticate and authorize every tool invocation; derive user ID from trusted session, never model parameters. Use read-only typed allowlisted financial tools with bounded dates/rows and exact SQL aggregates; no arbitrary generated SQL. Treat tool content and user input as untrusted; limit steps, output, timeout and model/provider selection. Reserve quota atomically before call, reconcile actual usage and release/expire reservations, handle concurrent requests, cancellation and provider failures. Free sample tokens env-configured; paid quota from entitlement. Do not upload local-only finance data without explicit approved consent/policy. Use minimized aggregates, redact logs, test prompt injection and cross-user data leakage. MCP adapter only if justified; verify protocol version at implementation.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
