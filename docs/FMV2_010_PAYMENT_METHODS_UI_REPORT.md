# FMV2-010 — Payment Methods Management UI
Date: 2026-12-17 | P04 IN PROGRESS | Feature branch, no deploy.
## Implemented
- src/components/PaymentMethodsPanel.tsx: independent management section within CashBoxesPage, owner-only mounting after authorizationReady. Live method list via rbac_fmv2_manage_methods_list; add/edit via rbac_fmv2_save_method. The same editor changes the display name, destination and active state (checkbox disables/restores); choices are dynamically loaded from actual boxes. Active methods require active destinations. Existing inactive methods may retain archived destinations until reactivated/reassigned. Loading/empty/error/retry and submit-in-progress states.
- src/pages/CashBoxesPage.tsx: embeds section only for verified platform owner; preserves previous treasury features.
- src/types/database.ts: PaymentMethodConfig interface matches SQL draft contract.
- src/lib/translations.ts: additional Arabic/English UI labels.
- FM-D34: place payment-method administration inside treasury page for discoverability, not separate navigation route. Restrict to platform owner to match server RPC. History remains unchanged by reassigning methods, as designed in previously tested SQL.
## Verified
- Tested commit 77c0ce6600b3a60f8f088af67a6a997105d0690f.
- [Frontend CI 49989523737](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49989523737), job 154089518963 completed/success, 10/10 reported steps. npm ci, typecheck, lint, offline Telegram 12/12 (0 failures), Vite build 448ms. Logs checked. Compilation only; no browser interaction testing or hosted RPC calls.
- No new SQL changes; prior synthetic SQL contract run 49988716985 remains evidence for backend behavior at its tested commit, not end-to-end coverage of this UI.
## Next / open items
P05: PaymentForm and QuickEnrollModal still fetch boxes and invoke old rbac_record_payment_v2, and PaymentsPage method filter remains static. Migrate both payment entry points to dynamic options + v3 writer with stable request ID per submission/retry; show linked box read-only; preserve currency/date/receipt/notes and handle partial quick-enrollment failures. Update payment history/filter/export and verify downstream receipts/ledger. Browser and role tests pending for P03/P04; unused-only hard delete is not implemented. P01/P02 gates (backup/staging, actual trigger compatibility, cleanup, migration, audit and concurrency) remain open. No deployment, no hosted SQL/data changes. Do not publish this branch against old DB.
