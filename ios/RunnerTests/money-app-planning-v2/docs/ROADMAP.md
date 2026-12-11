# Feature roadmap

- [T00 — Foundation](tasks/T00.md) (depends on None)
- [T01 — Email authentication and session lifecycle](tasks/T01.md) (depends on T00)
- [T02 — Social authentication](tasks/T02.md) (depends on T01)
- [T03 — User profile and admin management](tasks/T03.md) (depends on T01)
- [T04 — Finance taxonomy and local sync foundation](tasks/T04.md) (depends on T03)
- [T05 — Transactions](tasks/T05.md) (depends on T04)
- [T06 — Budgets](tasks/T06.md) (depends on T05)
- [T07 — Dashboard and reports](tasks/T07.md) (depends on T06)
- [T08 — Billing and subscriptions](tasks/T08.md) (depends on T03,T05)
- [T09 — Full backup, restore and multi-device sync](tasks/T09.md) (depends on T08,T07)
- [T10 — Ads and local notifications](tasks/T10.md) (depends on T08)
- [T11 — AI assistant and quota accounting](tasks/T11.md) (depends on T09)
- [T12 — Cross-platform release hardening](tasks/T12.md) (depends on T10,T11)
- [T13 — ARM64 staging and performance](tasks/T13.md) (depends on T12)
- [T14 — Production release and operations](tasks/T14.md) (depends on T13)

Execute in listed order by default, only after preceding task approval. Do not deploy incomplete entitlement stubs to production.
