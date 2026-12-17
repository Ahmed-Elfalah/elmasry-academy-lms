# FMV2-009 — Clean Start & Cash Box UI Foundation
Date: 2026-12-17 | Feature branch | Tested commit 221f98b4056ea1968baaeeeafdb661314e8690fe.
## Implemented source changes
- src/pages/CashBoxesPage.tsx: permission-gated edit and restore actions, new archive/restore RPC, confirmation and error/retry states, existing create/transfer/ledger preserved.
- src/components/forms/CashBoxEditForm.tsx: separate edit modal for name and owner, trimmed/length-validated fields, read-only EGP/USD balances, no editing opening balance or IDs, no direct writes. Uses rbac_fmv2_edit_cash_box.
- src/lib/translations.ts: bilingual labels for new operations.
- docs/fmv2-drafts/P02_ci_cleanup_rehearsal.sql: fixture-only scoped test inserts 5 demo payments, 2 expenses, 2 transfers. Verifies zero movement records after deletion and unchanged counts of 503 enrollments, 3 courses and 2 synthetic users; savepoint rollback restores 5/2/2, then repeats cleanup for seed/contract tests. Guard checks database name and fixture helper. No production cleanup script or execution.
- .github/workflows/fmv2-contract.yml: includes cleanup rehearsal before seed.
## Verified CI
- [Frontend run 49988717026](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49988717026), job 154086910249: success, 10/10 steps. npm ci, typecheck, lint, Telegram offline 12/12 (0 fail), Vite build 543ms. New UI compiles; not a browser interaction test.
- [SQL run 49988716985](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49988716985), job 154086910217: success, 7/7 steps; 8 named assertion-block notices, including synthetic demo cleanup rollback. Outer rollback verified. Prior cutover, routing and permissions assertions still pass.
## Limitations and decisions
FM-D32: begin frontend implementation on isolated branch while DB rehearsal gates remain open. Frontend calls new RPCs not deployed to TrainerPro; do not publish or connect this build to live for writes.
FM-D33: test clean-start on isolated synthetic movements, preserve student/course/enrollment/auth setup by default. Actual hosted cleanup requires verified backup/staging and real ledger-trigger/notification handling. Fixture does not simulate movement immutability triggers or outbox. No live data deleted, no hosted migration, no deploy.
P03 IN PROGRESS: existing create, edit and archive/restore source implemented; safe deletion policy and browser/role tests pending. P04 next: payment method management UI, then payment integration and dashboard. P01/P02 still open for actual backup/real-schema compatibility, audit integration, concurrent tests and final migration.
