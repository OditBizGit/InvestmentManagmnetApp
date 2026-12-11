---
name: subscription-payments
description: Implement or review subscription plans, purchases, billing and entitlements.
---

# Subscription Payments

Server authoritative entitlements; never trust Flutter purchase success or client clock. Verify provider receipts and signed webhooks, validate product/account binding, deduplicate event IDs, handle out-of-order events, refunds, expiry, restore and retries. Store minimum purchase metadata securely; never card data. Google Play/Apple billing for digital mobile subscriptions where required; Razorpay hosted checkout for web/direct desktop where allowed; verify current rules and platform support before implementation. Trial length, grace/retention and plan limits require owner approval. Test forged receipts, duplicate webhooks, refunds, expired trial, restore and paid sync. Do not use live payment credentials in tests.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
