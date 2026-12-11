---
name: devops-deployment
description: Implement or review ARM64 Docker, Nginx, GitHub Actions, migration and release.
---

# Devops Deployment

Use multi-stage ARM64 image with non-root user, pinned base/deps, minimal permissions, health/readiness, bounded resources and log rotation. Host PostgreSQL remains outside Docker, private firewall and restricted role/network, no public port. Nginx TLS and explicit proxy/timeouts/body limits. CI builds/tests/scans before staging; production requires explicit approval, backup/restore verification, serialized DbUp migration, immutable image digest, smoke checks and compatible rollback plan. Never assume schema downgrade safe. GitHub runner needs separate secure deployment auth; Mac alias oracle-money-app is not runner config. Do not connect or deploy without owner permission. Test on ARM64, keep secrets out of logs and artifacts.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
