# FMV2-007 — Live RPC compatibility and cutover review
Date: 2026-12-17. Read-only inspection of TrainerPro; no remote schema or data changes.
## Findings
- rbac_record_payment delegates to rbac_record_payment_v2; both currently accept arbitrary box and free-text method. The v3 UI alone cannot prevent old clients from bypassing the new routing. Retire both public RBAC writers at coordinated cutover; the original record_payment endpoint is already inaccessible to anon/authenticated.
- rbac_archive_cash_box currently archives active box without checking balance or method dependencies. Replace its frontend callers with rbac_fmv2_set_cash_box_active; retire old archive endpoint at cutover.
- rbac_create_cash_box and rbac_create_cash_box_v2 still exist. Keep v2 for existing UI, add a normalized active-name unique index after old names are checked; retire v1 from frontend access. Verify create-v2 validation and audit.
- record_expense locks the destination cash-box row FOR UPDATE and rejects inactive boxes. transfer_between_boxes locks both box rows in UUID order and rejects inactive boxes. Original helper functions are not executable by anon/authenticated; authorized RBAC wrappers call them. Existing transfer/expense behavior does not impose a sufficient-funds policy; do not silently add one.
- void_payment and void_expense currently lock only the financial row, not the corresponding cash box. Voiding may change a balance after archive and race with archive. Before enabling strict archive, lock box before financial row; payment reversal also takes the enrollment row first to coordinate with payment v3. Define policy for archived boxes (restore first, then void). Retain original audit/reversal behavior; no direct deletion in runtime. Verify lock order across all affected functions and concurrent sessions.
- Existing cash box immutability function protects EGP opening balance but its inspected body does not check opening_balance_usd. Verify whether any separate protection exists; ensure both currencies immutable after creation in reviewed migration.
- Four-argument rbac_list_payments_v2 currently grants anon execution. Revoke PUBLIC and anon, preserve authenticated access and verify authorization. No data leak established by this review.
## Proposed cutover sequence
1. Take verified backup or establish a real-schema staging baseline; freeze writes at cutover and coordinate frontend version.
2. Finalize and test additive schema and new endpoints; confirm all old frontend calls inventoried, role checks, audit integration and concurrency. Clean demo transactions only in authorized maintenance scope (FM-D18), preserve unrelated config.
3. Seed two active zero-balance boxes and five methods; assert exact mapping. Make method and request IDs mandatory for new payments after demo cleanup. Use database checks and retire old write access; legacy clients must refresh.
4. Execute draft permission/index/constraint gates only once coordinated app and DB are ready. Test both currencies, rollback, and fail closed. Deployment requires separate authorization.
5. Re-check actual grants, triggers, data, notification queue and live UI. Keep backups and release notes.
## Artifacts
- P02_cutover_prototype.sql is a guarded draft, not applied or tested yet. It intentionally omits the outstanding void/immutability/audit changes and cleanup, and is not sufficient by itself for release.
- No hosted changes; no claim of closure of P01/P02.
