# FMV2-008 — Expanded cutover and financial protection rehearsal
Date: 2026-12-17 | PASS on disposable PostgreSQL 17; not applied to TrainerPro.
## Verified run
- Tested commit 797a9d0c2059b8549cd2f4d2f674a6840181243e.
- [GitHub Actions run 49988058824](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49988058824), job 154084786956; 7/7 reported steps success.
- Logs show 7 explicit assertion-block notices: owner, restricted role, anonymous, persisted routing, cutover index/identity/USD guard, legacy write retirement, archived-box and void. Final ROLLBACK and independent absence of payment_methods confirmed. Counts refer to blocks/steps, not individual test cases.
## Changes
- [P02_protection_prototype.sql](fmv2-drafts/P02_protection_prototype.sql): independent USD opening-balance immutability trigger; replacement RBAC void wrappers check auth and permissions, lock enrollment then box for payment and box for expense, delegate to existing void helpers, refuse inactive destination.
- [P02_cutover_assertions.sql](fmv2-drafts/P02_cutover_assertions.sql): duplicate normalized active box name rejected; USD edit rejected; method/request IDs nonnullable; legacy payment and archive denied; authenticated read retained; archived-box void rejected, active-box void succeeds and updates USD collection.
- [Fixture](fmv2-drafts/P02_ci_fixture.sql) uses synthetic legacy RPCs and mock void helpers. [CI](../.github/workflows/fmv2-contract.yml) assembles protection and cutover modules in same rolled-back transaction.
- FM-D30 (proposed): restore archived treasury before reversing financial entries; preserve original void helper behavior. FM-D31: independent USD opening-balance guard complements existing trigger.
## Read-only hosted cleanup preflight
Catalog query found no foreign keys referencing payments, expenses, or cash_box_transfers; inspected listed noninternal triggers on these tables and cash_boxes are enabled, none marked ON TRUNCATE. This is metadata, not proof of safe cleanup. Existing notification/audit history and indirect dependencies must still be assessed. No cleanup SQL executed. Proposed isolated maintenance plan remains: preserve all unrelated data, review exact scope, backup/restore, notifications and transactional rollback; do not disable permanent protections or use blanket CASCADE/reset.
## Limitations
Synthetic fixtures do not prove real hosted helper behavior, auth policies, audit or notification side effects. Actual concurrent multi-session locking not tested; sequential void/archival behavior only. Verify real payment/expense immutable foreign keys and helper grants before final migration. No backup/restore verification, staging clone, live modifications, deployments or UI changes. P01/P02 remain open. Earlier frontend baseline run passed but new UI is not built.
## Next
Draft and rehearse scoped cleanup with explicit fixture row counts and rollback; verify backup or staging and actual trigger semantics. Then implement the UI in the feature branch. Do not apply drafts to hosted project.
