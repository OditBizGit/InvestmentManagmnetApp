# AI-assisted development starter pack

Copy these planning files to the root of a new private Git repository. They contain no application source or secrets. Review proposed decisions first. Use Codex locally with repository-scoped access and approval controls, not unrestricted production access.

1. Open repo in VS Code / Codex.
2. Read AGENTS.md and docs/REQUIREMENTS.md.
3. Use the first prompt in docs/PROMPTS.md to plan T00 only.
4. Approve, implement, test, review, approve commit; repeat for each task.

Suggested repository folders: `apps/flutter/`, `backend/src/Money.Api/`, `backend/src/Money.Migrations/`, `backend/tests/`, `database/migrations/`, `infra/`, `tests/performance/`, `.github/workflows/`.

Keep real .env and credentials out of Git. All tasks are currently unstarted. This pack is a plan, not a tested implementation.

## Version 2
Adds 13 project-local specialized skills, detailed server and offline auditing, test evidence, security/performance gates and expanded acceptance criteria for all 15 tasks. Extract with hidden `.agents` directory intact. Start with T00 planning prompt in docs/PROMPTS.md. No code, SQL migration execution, production access or test runs are included in this planning package. Existing V1 project decisions remain proposed/open unless the owner explicitly approves them.
