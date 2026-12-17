# FMV2-006 — PostgreSQL contract test report
Date: 2026-12-17 | Result: PASS on synthetic PostgreSQL 17 | Not a live/staging migration
## Evidence
- Workflow: [.github/workflows/fmv2-contract.yml](../.github/workflows/fmv2-contract.yml)
- Tested commit: caa5492a3b9ea2afb964e85bc38321c94da60e96
- [Actions run 49986755416](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49986755416), job 154080541301, completed/success; all seven reported steps success.
- Read job logs; at 05:49:37 UTC all four explicit notices appeared: owner assertions passed, restricted role assertions passed, anonymous assertion passed, persisted routing assertions passed. SQL ended ROLLBACK; independent psql check confirmed payment_methods absent afterward. No assertion errors.
- Fixture commit c0d5ffa57b05f1c84412cd2ead8294646f21c251; assertion commit 41a74ba40467bf016c622d950f0e4338a42fc697.
## Covered in this run
- Schema, management and seed modules compiled/executed together; seed expected exactly 2 active boxes, 5 active methods, exact associations, zero opening balances and selected direct grants denied.
- Dashboard counted 502 active CMA enrollments (501 EGP + 1 USD) without 500 cap, excludes dropped, separates EGP and USD; zero-paid and USD partial-payment balances correct.
- Rename box without losing linked method destination, prevent archival with active methods; create method, deactivate/remove from payment options, restore.
- Payment v3 routes through method's box; repeat request returns original payment id; one actual payment inserted; overpayment rejected; stored original method text, correct cash box and currency.
- Restricted role sees operational data and is denied finance and method management; anonymous role denied operational RPC.
- Final rollback confirmed.
## Limits and next gates
Fixture is synthetic, not a verified clone of TrainerPro. Mock permission functions and minimal box guard do not validate actual hosted RBAC/trigger/outbox definitions. No real user data or notification calls, no hosted writes, no deployments. No PostgreSQL local binaries; GitHub Actions solved the isolated SQL execution blocker. This is not complete P01/P02 acceptance. Pending: actual backup/restore or verified staging baseline; fresh frontend checks; real-schema compatibility including legacy RPC cutover, expense/transfer/void lock behavior, audit integration, safe deletion policy, cleanup rehearsal and race tests. No live mutation until reviewed migration and approval. Do not count individual assertions as separate tests without instrumenting them.
## Reproduce
Push a change to docs/fmv2-drafts/** or workflow on feature/financial-management-v2. Workflow builds disposable postgres:17, assembles modules within one transaction and rolls back. No Supabase credentials or deployment step.
