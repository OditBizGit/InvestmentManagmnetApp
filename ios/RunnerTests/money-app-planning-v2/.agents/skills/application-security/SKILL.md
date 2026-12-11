---
name: application-security
description: Threat-model, harden or review application, API, data and infrastructure security.
---

# Application Security

Threat model per feature: assets, trust boundaries, abuse cases and mitigations. Deny by default, validate ownership independently of client IDs, minimize data and permissions. Check injection, IDOR/BOLA, CSRF, XSS, SSRF, rate limiting, oversized payloads, secrets, logs, dependency and image scans. Validate TLS, CORS allowlist, proxy headers and production Swagger restrictions. Never expose production secrets or financial data to AI. Use synthetic data and approved staging for ZAP; no destructive tests in production. Report severity, evidence, fix and residual risk; block critical/high findings pending owner-approved remediation, never suppress scanner silently.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
