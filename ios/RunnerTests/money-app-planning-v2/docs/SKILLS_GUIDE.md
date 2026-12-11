# Skills selection

Project-local skills are under `.agents/skills/<name>/SKILL.md`. Use applicable skills only; if your coding client does not discover them automatically, explicitly reference the paths. Do not load all skills for every task. Root AGENTS.md governs approval; skills do not authorize implementation.

| Task | Primary skills (add testing/security/review as relevant) |
|---|---|
| T00 | flutter-development, dotnet-development, postgresql-development, devops-deployment |
| T01–T03 | authentication-security, flutter-development, dotnet-development, postgresql-development, database-auditing |
| T04–T06 | flutter-development, dotnet-development, postgresql-development, database-auditing, offline-synchronization |
| T07 | flutter-development, postgresql-development, performance-optimization |
| T08 | subscription-payments, database-auditing, authentication-security |
| T09 | offline-synchronization, database-auditing, postgresql-development |
| T10 | flutter-development, subscription-payments, application-security |
| T11 | ai-integration, application-security, dotnet-development |
| T12–T14 | testing, code-review, application-security, performance-optimization, devops-deployment |

Read testing for implementation checks and code-review for independent review. Read audit specifications for any mutation. Verify current package/provider/platform documentation when implementing, not by blindly selecting latest versions.
