# FMV2 P01 — Live catalog verification (FMV2-002)
Date 2026-12-17 | Status: read-only database inventory verified; P01 IN PROGRESS.
User connected Supabase and approved proceeding with read-only inspection. No hosted changes, notifications, deployments or database backup were performed.

## Evidence
- TrainerPro project identity matches historical reference; status ACTIVE_HEALTHY; PostgreSQL 17. The previously existing staging project is INACTIVE; no Supabase development branches returned. Do not assume a usable staging environment.
- Supabase list_tables (public, verbose), list_migrations and list_branches succeeded. Seven read-only SQL SELECT checks succeeded: constraints, triggers, RPC signatures/EXECUTE, table grants/RLS, legacy box dependencies, existing method categories, and selected function permission-check/search_path indicators. These are individual equivalent catalog queries, not execution of the entire baseline SQL file. No row-level personal data, private balances or raw function bodies included in this report.
- Live tables confirm cash_boxes.cash_box_id, payments.payment_id, cash_box_transfers, enrollments.enrollment_id. All seven relevant tables have RLS enabled and no authenticated direct SELECT/INSERT/UPDATE/DELETE or anon SELECT table privileges in checked catalog results.
- There is no public.payment_methods table; payments.method is nullable varchar, not a method FK, and no method-enum check appears in checked payment constraints. Payment/cash-box and enrollment FKs use RESTRICT; enrollments has UNIQUE(student_id, course_id). Currency EGP/USD and enrollment/course status constraints verified.
- Legacy boxes are all active and referenced by historical transactions; do not hard-delete or repurpose their identity arbitrarily. Existing method text values are generic. Historical rows cannot always identify intended owner/channel; preserve them as legacy and avoid inventing attribution.
- Active immutability triggers for cash_boxes, payments, expenses and cash_box_transfers verified, plus notification triggers for archive and financial movements. Do not disable them to clean demo data; consider outbox effects when performing any future authorized write.
- Key payment/list/finance/cash-box endpoints exist and are SECURITY DEFINER. The selected five RPCs mention permission checks and have an explicit search_path. These lexical checks are not proof of effective authorization.
- An unexpected anon EXECUTE grant is present on four-argument rbac_list_payments_v2(integer,integer,uuid,uuid). The body mentions permission checks but anonymous access behavior is not tested. Record as least-privilege finding, not proven data leakage. Review actual authorization and revoke unnecessary execution in a reviewed migration, then test roles.
- Only four hosted migration ledger entries returned: 20261021214608, 20261022230000, 20261023110000, 20261030120000. Local migration inventory was 22 at pinned main. Live v2 currency structures/functions exist although the corresponding source migration is absent from ledger. Do not replay or repair migration history blindly.
- Local environment independently rechecked: git 2.47.3, Node v22.16.0, npm 10.9.2; git ls-remote failed DNS (exit 128). Fresh local build/tests and git status not available. Main historical CI success is not a current feature test.

## Decisions / recommendations
FM-D15 (engineering recommendation): create the two new logical boxes and five methods with stable IDs, preserve legacy boxes and historical payment text; reconcile or transfer balances with approved accounting operations before archiving old boxes. If owner attribution for demo history is ambiguous, keep it explicitly legacy. No arbitrary balance zeroing, trigger bypass or ledger rewrite.
FM-D16: verify and remediate excess anon execution as part of reviewed P02 security work; do not claim a breach without evidence.
FM-D17: use additive versioned migration against verified live catalog; stage/test on a verified disposable baseline or restored staging project, not the broken historical migration chain. Actual backup/restore capability and deployment authorization remain pending.

## Next gate
P01 live catalog/ledger and dependency inventory complete. Still need actual DB backup or an agreed verified staging baseline, fresh local checks in an environment with GitHub/dependency access and hosting target verification. Do not mark P01 complete or apply P02 SQL until those gates are addressed. User may approve scoped demo cleanup later; no destructive operation occurred.
