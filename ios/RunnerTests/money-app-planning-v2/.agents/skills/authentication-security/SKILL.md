---
name: authentication-security
description: Implement or review login, JWT sessions, passwords, roles and social authentication.
---

# Authentication Security

Use server-side adaptive password hashing and HTTPS; never client reversible encryption or stored passwords. Separate token types/audiences and validation, short access lifetime, hashed refresh token records, atomic rotation/reuse detection and revoke session family; use verified userId/sub, issuer, audience, expiry and algorithm allowlist. Rate-limit auth and avoid account enumeration; one-time hashed verification/reset tokens. Native secure storage; web refresh HttpOnly Secure SameSite cookie with CSRF controls and in-memory access token subject to approved design. Social OAuth/OIDC authorization code + PKCE where applicable, state/nonce, provider verification and safe account linking; no unverified email linking. Test replay, parallel refresh, revoked/inactive users, wrong token type, cross-user access, logout, token expiry and platform support.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
