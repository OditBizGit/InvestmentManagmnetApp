# Reusable prompts

## Plan a task (start here)
Read AGENTS.md, docs/REQUIREMENTS.md, docs/DECISIONS.md, docs/STATUS.md and docs/tasks/T00.md. Inspect only relevant files. Prepare a short implementation plan, proposed files, decisions, security risks and acceptance tests. Do not edit application files or run deployment commands. Stop for my approval.

## Implement an approved task
I approve implementation of T00 only. Follow its approved plan and AGENTS.md. Implement the smallest complete change. Run appropriate formatting, analysis, build, tests and security checks. Update status and task evidence. Report actual results and blockers concisely. Do not commit, deploy or start another task. Stop for review.

## Independent review
Review the diff for T00 against its acceptance criteria. Check correctness, authorization, data isolation, security, cancellation, error handling, performance, and tests relevant to scope. Identify findings by severity and file/line. Do not edit. Do not repeat passed checks without evidence.

## Fix review findings
Fix only confirmed findings for T00. Add regression tests and rerun affected gates. Report results; stop for my approval.

## Approve and finish
I approve T00. Update the status with actual evidence and owner approval. Create the reviewed commit only; do not deploy or implement T01. Give the commit hash and next task ID.

Replace T00 with the actual task ID for later tasks. In a new agent session, read the status and current task instead of pasting the entire history. Use a read-only review session for independent checking. Deployment is a separate explicitly approved action.

## V2 concise task prompts
Planning: `Plan Txx only. Follow AGENTS.md, task file, relevant skills and decision/status docs. Identify open decisions, risks and tests. No edits; wait for approval.`
Implementation: `Approved: implement Txx only. Apply relevant skills and definition of done. Run real checks, update status/evidence, report blockers. No commit/deploy/next task; stop.`
Review: `Review Txx diff independently using code-review and relevant skills. Report severity, file/line, evidence and fixes. No edits.`
Closure: `I approve Txx as complete [and authorize commit if desired]. Record approval only. Do not start another task.`
