# FMV2-016 — Release rehearsal and staging recovery
2026-12-17 | Feature branch | No TrainerPro mutation or deployment
## Staging recovery
- Verified organization plan free via get_organization. Existing trainerpro-phase0-staging was INACTIVE, project ref kxdfconqflveqeozanaw.
- Under user's continuation approval, restore_project for existing staging returned success=true. No new project, branch, paid plan upgrade or production restore. Last observed COMING_UP; readiness not established. Do not query or migrate until ACTIVE_HEALTHY. Billing not independently verified beyond free subscription and successful existing-project restore.
- TrainerPro urmkcixqpoqkiosihhal untouched. Staging restore is NOT a backup of current TrainerPro. Production backup/restore remains unverified; free plan documentation describes pause/restore and recommends independent logical backups where appropriate. Verify secure backup path outside public repo; never pause TrainerPro merely to create backup.
## Rehearsal
- Commit 7b48000cd63b26d6d5233c952328800404a086a7 adds P02_ci_release_rehearsal.sh, P02_release_postflight.sql and P02_ci_concurrency.sh, integrated in isolated SQL CI.
- First existing 12-block rollback contract, then assemble all current prototype modules, commit ONLY to loopback fmv2_ci with fixture marker, assert two active boxes/five exact seeded methods (seed checks), no financial movements, preserved fixture courses/enrollments/users, RLS and selected grants. This is not a hosted migration; fixture cleanup deliberately differs from production immutability/outbox behavior.
- Independent PostgreSQL sessions exercise duplicate submission with same request ID, seal-first versus late writer, writer-first versus reconciliation. These test actual separate DB sessions, not browser mock state.
- [SQL run 49995830926](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49995830926) completed successfully, job 154110123667, 9/9 reported workflow steps. Logs verified 12 named rollback assertion blocks, committed clean-start postflight, and independent session concurrency 3/3. The sealed-request error was expected and checked by the test.
## Release gates
1. Staging ACTIVE_HEALTHY, compare actual schema/column types/functions/grants/RLS/triggers/migration ledger with production; do not replay incomplete historical ledger.
2. Verify current production backup (secure owner-controlled backup, restore evidence). No credentials or private records on GitHub.
3. Review actual financial movement immutability/outbox/audit effects; approved scoped cleanup only, exact preflight counts, rollback and notification isolation. Preserve admins/auth/RBAC/settings/courses/students/enrollments by default.
4. Generate final migration via supported CLI once real-schema rehearsal validated; no prototype execution on production. Verify advisors, role tests, concurrency beyond payment request locks (box/method/archive/void), actual UI and release rollback.
5. Coordinate database and frontend cutover only after explicit approval; legacy endpoints retired at coordinated cutover, not earlier.
FM-D43: restore existing free-plan staging without plan upgrade; do not treat restore as current production backup. FM-D44: committed synthetic rehearsal plus independent session concurrency checks before final migration.
