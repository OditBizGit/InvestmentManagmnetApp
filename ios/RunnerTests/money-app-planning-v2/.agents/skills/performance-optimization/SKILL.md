---
name: performance-optimization
description: Benchmark or optimize API, SQL, Flutter and resource use.
---

# Performance Optimization

Measure first, use representative seeded data and production-like ARM64 staging; avoid production load tests. k6 baseline, ramp/load, spike, stress, soak and recovery with agreed workload; record p50/p95/p99, throughput, error rate, CPU, RSS, GC, pool saturation, DB locks and slow queries. Separate AI/export/sync workloads. Compare before/after under identical conditions; avoid caching private financial data without ownership/invalidation. Use bounded pagination, projections, batching, async I/O and suitable indexes. Initial pool cap 20 and p95 CRUD 200 ms are hypotheses, not guarantees. Do not introduce Redis/microservices without measured need. Report bottlenecks and repeat measurements.

Follow root AGENTS.md and the current approved task. Stop at the owner approval gate.
