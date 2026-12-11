# Decision log — proposed, not owner approved

| ID | Proposed decision | State |
|---|---|---|
| D01 | Modular monolith, feature folders; single repository | Proposed |
| D02 | Server password hashing + TLS, not reversible/client password encryption | Proposed |
| D03 | Native secure token storage; web HttpOnly cookie refresh with CSRF protection and short-lived in-memory access token | Proposed |
| D04 | Local-first UUIDs, versions, outbox, server cursor, tombstones; no silent financial conflict overwrite | Proposed |
| D05 | Trial measured server-side, exactly 30 days proposed; retention/expiry grace and account deletion policy TBD | Proposed |
| D06 | Signed/verified store receipts; Play Billing/StoreKit on mobile where required, Razorpay on web/desktop | Proposed |
| D07 | Free AI after trial: consented ephemeral local aggregates or disable data chat; choose before AI implementation | Open |
| D08 | Typed read-only financial tools first; MCP adapter later if justified; no arbitrary LLM SQL | Proposed |
| D09 | Currency defaults, multi-currency rules, transaction type direction, timezone and rounding rules | Open |
| D10 | Google/Facebook/Apple sign-in availability per platform, OAuth redirects, recovery email provider | Open |
| D11 | Ad placement/consent, desktop/web fallback, notification cadence | Open |
| D12 | Performance workload/SLOs and backup RPO/RTO, validate via staging benchmarks | Open |
| D13 | Production Swagger password plus HTTPS and optional VPN/IP restrictions; protect OpenAPI JSON too | Proposed |
| D14 | Admin may manage accounts but cannot read private financial data by default | Proposed |

Record owner decisions with date, rationale and affected task. Do not silently resolve open product policies.

| ID | Additional proposed decision | State |
|---|---|---|
| D15 | Trigger audit with transaction-local trusted actor, explicit system actors, allowlisted snapshots and append-only runtime permissions | Proposed |
| D16 | Local audit/outbox atomic; client history unverified; historical audit upload, retention and privacy policy | Open |
| D17 | Audit access roles, no-op update policy, IP collection and pseudonymization on account deletion | Open |
