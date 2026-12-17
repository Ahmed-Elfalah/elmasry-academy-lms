# FMV2-020A — Guarded release candidate and backup gate
2026-12-17 | NO-GO for production until backup and final acceptance.
- Read-only exact production inventory: 5 payments, 2 expenses, 2 transfers, 3 boxes, zero nonzero opening balances, 5 students, 2 courses, 5 enrollments. No incoming movement FK or TRUNCATE trigger found. Outbox 31 sent, no pending/retry/processing at inspection. Staging retains different legacy data.
- Commit ce8f7b19e751cc07f035acf0d80ed231c2a5f1b6 adds P04_release_cleanup_candidate.sql (explicit review gate, exact count/nonzero balance/FK/trigger/outbox checks, scoped TRUNCATE CONTINUE IDENTITY RESTRICT), P04_release_notification_candidate.sql (only new maintenance archive outbox entries terminal; existing audit/outbox preserved), P04_ci_release_guard_fixture.sql (actual inspected movement guard and notification routing bodies with minimal synthetic tables), P04_ci_release_guard_rehearsal.sh. CI-only assembly, NOT a production migration. No actual hosted deletion or notification. Does not disable triggers. Normal runtime delete protection retained.
- Verified SQL CI 50000371334, job 154124919293, success 10/10 workflow steps; logs confirmed 12 prior contract blocks, real-body DELETE guard, scoped cleanup, seed, legacy cutover, notification isolation, rollback, committed synthetic rehearsal, concurrent sessions 3/3. https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50000371334
- FM-D49: reviewed clean-start maintenance scope only; preserve audit trail and suppress newly generated maintenance delivery; no identity reset, no CASCADE. Prior staging acceptance is SQL-only, not browser/login against hosted API.
## Backup is a hard release gate
Current account is Free; available connector has no database dump/backup operation. Official documentation recommends CLI logical export on Free: https://supabase.com/docs/guides/platform/backups and https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore . Do not pause production or put dump/password/access token in GitHub/chat. On owner-controlled machine with Supabase CLI and Docker, use TrainerPro Connect > Session pooler connection string privately; run CLI help and then export roles/schema/data into an encrypted private location:
```bash
supabase db dump --help
supabase db dump --db-url "$DB_URL" -f roles.sql --role-only
supabase db dump --db-url "$DB_URL" -f schema.sql
supabase db dump --db-url "$DB_URL" -f data.sql --use-copy --data-only
```
Freeze writes while making consistent exports. Verify nonempty files/checksums, restore on isolated compatible local Supabase (not TrainerPro, not existing staging with legacy data), compare counts/schema/auth/RBAC and verify restore. Storage objects and service configuration separately if needed. Share only confirmation and non-sensitive verification summary, not dump or connection string.
## Remaining before GO
1. Backup/restore evidence. Read-only inventory and staging restore are not production backup. No connector capability to create/verify full backup.
2. Finish release migration generation/review on verified baseline; actual FK/trigger/outbox checks and exact reviewed row set under maintenance locks (counts alone cannot prove rows unchanged). Confirm write and dispatcher quiescence; no new notification delivery. Review audit integration, permissions and hosted frontend/login. Ensure coordinated DB/frontend cutover and rollback plan.
3. Explicit approval for final production operation and deploy. Do not apply drafts or synthetic scripts to TrainerPro, do not replay incomplete historical migration ledger.
P01/P02/P07 open. No production mutations, merge or deployment.
