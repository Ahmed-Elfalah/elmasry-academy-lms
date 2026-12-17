# FMV2 P01 — Foundation and baseline
Date: 2026-12-17 | Checkpoint FMV2-001 | Status: IN PROGRESS / external access blocked.
Scope: repository inventory and safe development foundation; no application or hosted database changes.

## Verified evidence
- Protected main HEAD: a3ffe4b4830c2718d212d7681e2a17c8fd43b51f.
- Documentation PR [#5](https://github.com/Ahmed77khaled/elmasry-academy-lms/pull/5) open, mergeable when checked; one file at original head 41bf25905da3fc1139e007a4885fe756d527c395. No checks reported for that documentation commit.
- Created feature/financial-management-v2 from 41bf25905da3fc1139e007a4885fe756d527c395, which includes the project memory. Existing branches preserved. Main unchanged.
- Main's GitHub Actions push workflow "Deploy Cloudflare Pages preview" completed successfully for the pinned main HEAD; deploy-preview check also success. Historical CI evidence, not a fresh local test or authenticated live smoke test.
- Source workflow runs npm ci, typecheck, lint, test:telegram, build, then Cloudflare preview deployment on main pushes. Docs-only merge can trigger deployment; leave PR #5 open until deployment authorization. Separate Telegram outbox SQL CI is path-filtered and uses synthetic PostgreSQL 16 fixture. No new CI execution claimed.
- package.json: React 18.3.1, Vite ^8.3.5, TypeScript ^5.5.3, Supabase JS ^2.57.4, Tailwind ^4.3.35. 22 migration files on pinned main. Existing historical schema mismatch remains unresolved.
- Local runtime git 2.47.3, Node v22.16.0, npm 10.9.2. git ls-remote failed (DNS could not resolve github.com, exit 128). No local clone, git status or npm checks possible here. GitHub connector reads/writes scoped branch files successfully.
- Supabase connection not available in this session; no live catalog/ledger, actual balances, verified target, backup or hosted SQL performed.
- Prepared [read-only catalog preflight](../supabase/verification/fmv2_baseline_readonly.sql) (commit 8bbee8d6faea955f5de183cf4f5cc19f8491e02f). Draft, not executed or validated on PostgreSQL. Returns metadata only; does not mutate DB or select student/payment row data.

## Impact inventory
| Area | Paths / dependency |
|---|---|
| Dashboard | src/pages/DashboardPage.tsx; course list/enrollment/financial summary RPCs; database-side aggregate and permissions |
| Cash boxes | src/pages/CashBoxesPage.tsx, CashBoxForm.tsx; list/create/archive/transfer RPCs; ledger and opening-balance protection |
| Payment entry | PaymentForm.tsx, QuickEnrollModal.tsx; rbac_record_payment_v2; mapping enforced server side |
| Downstream | PaymentsPage, receipts, course/student details, ledger, exports, filters, audit/notification consumers; inspect exact callers during P02/P05 |
| Security | AGENTS.md, RBAC migrations, versioned RPC grants, immutable ledger, Arabic/English translations, EGP/USD |

## Decisions / risk controls
FM-D12: Keep implementation isolated; do not merge documentation into main yet because its workflow triggers preview deployment. Maintain latest checkpoint on feature branch and a pointer from documentation branch for handoff.
FM-D13: Demo-data cleanup allowed in principle but never drop/reset the hosted schema or replay mismatched migration chain. First verify live target/catalog/constraints/grants and migration ledger, then decide a scoped cleanup and backup/restore strategy. Preserve Auth, RBAC, settings, unrelated data. Use metadata-only output and do not commit sensitive information.
FM-D14: Git commit checkpoint is a source backup, not a database backup. Before mutations obtain an actual verified database backup or an agreed disposable/staging baseline; document restoration method and do not put backup contents in public repo.

## P01 exit checklist
- [x] Verify default branch and HEAD.
- [x] Review existing source paths, migrations, CI and historical checks.
- [x] Create isolated feature branch with memory.
- [x] Prepare read-only catalog inventory and record blockers.
- [ ] Obtain connected/authorized live DB read access; verify project identity and catalog, migration ledger, permission/trigger behavior.
- [ ] Confirm safe non-sensitive inventory of existing boxes/methods and test-data cleanup boundaries.
- [ ] Establish actual backup/restore or verified staging baseline.
- [ ] Clone/run git status and fresh typecheck, lint, build and mocked notification tests in an environment with repository/dependency access.
- [ ] Verify hosting and update baseline with evidence.
Do not mark P01 complete until gates are satisfied. P02 may be designed as a draft but do not apply any migration based only on historical docs.

## Next exact step
Connect authorized Supabase project; identify target first. Run reviewed read-only catalog preflight, inspect migration version list if present, reconcile source and catalog, then document backup/staging and test results. No deployment or remote write without explicit approval.
