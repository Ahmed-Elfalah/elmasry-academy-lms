# PROJECT MEMORY — Elmasry Academy LMS
Living handoff and execution ledger | Updated 2026-12-17 | FMV2-024 | FMV2-023 owner-approved merge and Cloudflare Preview deployment succeeded; authenticated browser acceptance remains.
Repository: https://github.com/Ahmed77khaled/elmasry-academy-lms

**Continuation pointer (2026-12-17):** The active development branch is [`feature/financial-management-v2`](https://github.com/Ahmed77khaled/elmasry-academy-lms/tree/feature/financial-management-v2). Its [PROJECT_MEMORY.md](https://github.com/Ahmed77khaled/elmasry-academy-lms/blob/feature/financial-management-v2/PROJECT_MEMORY.md) contains the newer FMV2-001 checkpoint. Read that branch for current progress; the remainder of this file is the original FMV2-000 baseline. PR #5 remains open to avoid triggering unapproved preview deployment.

## 0. Resume prompt
اشتغل معايا كـ Senior Full-Stack Engineer وSupabase/PostgreSQL Architect وQA Lead على الريبو اللي هبعته. اقرأ PROJECT_MEMORY.md من main أولًا، ولو مش موجود افتحه من فرع docs/project-memory-fmv2. اقرأ AGENTS.md وPROJECT_CONTEXT.md وREADME.md وdocs/MASTER_AI_PROJECT_PROMPT_AND_ROADMAP.md، وافحص آخر commits والفروع والـ PRs والملفات المرتبطة بالمرحلة الحالية. حدد آخر مرحلة مكتملة بالأدلة، الحالية، والخطوة التالية والعوائق. لو طلبت تنفيذ، كمل فعليًا من آخر نقطة موثقة، اختبر ووثق كل تغيير وحدث PROJECT_MEMORY.md قبل نهاية كل جلسة وقبل الانتقال لمرحلة جديدة. لو طلبت مراجعة أو تخطيط فقط، متعدلش الكود. حافظ على التصميم والأمان والصلاحيات والعملات المستقلة، ولا تبدأ من الصفر أو تكرر مرحلة مكتملة بدون سبب موثق. البيانات تجريبية ومسموح إعادة تنظيمها عند الحاجة، لكن لا تنفذ SQL مستضاف أو حذف بيانات حية أو commit/push/deploy بدون الموافقة الصريحة المناسبة وتعليمات AGENTS.md. لا تخترع نتائج أو تدعي تنفيذًا لم يحصل. لو الوصول ناقص وضح العائق. كلمني بالمصري الواضح.

## 1. Project identity and source-of-truth hierarchy
- Elmasry Academy LMS / TrainerPro: cloud training management and finance system; React 18, TypeScript, Vite, Tailwind CSS, Supabase PostgreSQL, useQuery, Lucide, existing Obsidian theme, Arabic RTL + English localization.
- Keep independent EGP/USD ledgers and amounts. Preserve audited immutable financial operations and permission-checked RPCs/RBAC.
- Read [AGENTS.md](AGENTS.md) for binding workflow/security rules, [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) for history, [README.md](README.md) for schema warnings, [previous master roadmap](docs/MASTER_AI_PROJECT_PROMPT_AND_ROADMAP.md) for earlier requirements. Preserve all earlier docs; this file is the current FMV2 requirements and status ledger, not a replacement for the actual code and verified database.
- Earlier documentation has dated/inconsistent hosting and version claims; verify current package.json, CI, deployment and database before relying on them.
- Public repository: never include credentials, tokens, student/admin records, actual private financial amounts, contact details, backup contents or secrets in this file.

## 2. Approved decisions — Financial Management V2 (2026-12-17)
| ID | Decision |
|---|---|
| FM-D01 | Main dashboard: number of active registered students per active course (CMA, System, and dynamically added courses). |
| FM-D02 | Each active course has independent financial card/icon with agreed total, collected, remaining; suggested collection ratio. No hard-coded course list. |
| FM-D03 | Start with exactly two active cash boxes: خزنة المصري and خزنة يحيى. Additional boxes from UI without code. |
| FM-D04 | Create/edit name and owner/archive/restore boxes from UI; retain transfer and ledger. Rename must not change ID or balance. |
| FM-D05 | Initial five payment methods and automatic routing below. |
| FM-D06 | Add/edit/assign/archive/restore methods from UI; persist in database, not frontend static options. |
| FM-D07 | Current data is demo/test; cleanup and reorganization allowed in principle. Preserve admins/auth/config unless separately approved. No indiscriminate hosted reset or bypass of explicit execution approval. |
| FM-D08 | Seven-phase plan, isolated feature branch, backup, verification and documentation per phase. |
| FM-D09 | Retain RBAC, audit, reversals/void semantics, separate currencies and existing visual identity. |
| FM-D10 | Aggregate metrics in database, fix 500-record cap; distinguish unique students from course registrations. |
| FM-D11 | Proposed safeguard: normal operation hard delete only genuinely unused empty boxes/methods through reviewed permission-checked endpoint if safe; otherwise archive. Existing database blocks cash-box hard DELETE; do not bypass ledger protection. |
| FM-D18 | USER CONFIRMED (2026-12-17): platform has not launched; existing transactions and values are entirely test/demo data, not real financial activity. Existing demo data can be modified or cleaned as needed. No requirement to preserve or migrate fictitious balances into new active boxes. Target a clean pre-launch financial state. This supersedes FM-D15's assumption that old balances must be carried forward. Preserve normal runtime ledger protections, Auth/admins, roles, permissions, settings and unrelated data. |

### Initial payment methods (approved)
| Method | Cash box |
|---|---|
| إنستاباي المصري | خزنة المصري |
| أورانج كاش المصري | خزنة المصري |
| نقدًا — المصري | خزنة المصري |
| فودافون كاش يحيى | خزنة يحيى |
| نقدًا — يحيى | خزنة يحيى |

First method was interpreted as InstaPay in the recap accepted by user. Cash boxes are accounting destinations, not individual payment channels. Selecting method automatically shows destination, read-only; backend enforces mapping. Archived box/method cannot receive new payments. Resolve references and demo-data cleanup before archiving/removing old boxes; do not carry fictitious balances forward just to preserve them.

## 3. Repository baseline (read-only review of main, 2026-12-17)
- [DashboardPage.tsx](src/pages/DashboardPage.tsx): already computes active course enrollment counts and financials but shows combined finance card with small per-course paid/expected breakdown; courses/enrollments queries capped at 500. Need independent cards and permission-checked DB aggregation.
- [CashBoxesPage.tsx](src/pages/CashBoxesPage.tsx): creation, archive, active/archived list, transfers, ledger already exist; rbac_list_cash_boxes_v2 and rbac_archive_cash_box; rename/restore UI not found.
- [CashBoxForm.tsx](src/components/forms/CashBoxForm.tsx): create via rbac_create_cash_box_v2, transfer via rbac_transfer_between_boxes; no edit mode. Opening balance is protected.
- [PaymentForm.tsx](src/components/forms/PaymentForm.tsx) and [QuickEnrollModal.tsx](src/components/forms/QuickEnrollModal.tsx): separate method and box selections; hard-coded Cash, Bank Transfer, Vodafone Cash, InstaPay; rbac_record_payment_v2.
- [PaymentsPage.tsx](src/pages/PaymentsPage.tsx): static method display/filter options. Also inspect receipt, course/student details, ledger, dashboard transaction list, export, translations, audit and notifications.
- [database.ts](src/types/database.ts): existing CashBox, Payment, EnrollmentBalance, CourseFinancialSummary, DashboardMetrics types.
- [008 protection](supabase/migrations/202610210008_protect_cash_boxes_opening_balance.sql) prevents cash-box hard DELETE and protects identifiers/opening balances.
- [RBAC write endpoints](supabase/migrations/20261021224905_rbac_permission_checked_write_endpoints.sql) include archive; [currency v2 migration](supabase/migrations/20261030130000_course_enrollment_currency_v2.sql) includes payment, list/create box, course financial summary endpoints. Verify actual live definitions first.
- Historical migration mismatch: early files use id/cash_transfers while hosted schema uses cash_box_id/payment_id/cash_box_transfers; incomplete remote ledger. Do not run db reset/db push or replay old migrations on hosted DB. Build disposable/staging environment only from verified baseline.
- Live DB schema, balances, methods, migration ledger and hosting not independently verified in this review.

## 4. Approved roadmap and phase ledger
| Phase | Work and exit gate | Status |
|---|---|---|
| P01 Foundation | Inspect branch/HEAD/CI/working tree, dependencies, authorized read-only live schema/ledger, backup/restore plan, isolated feature/financial-management-v2 branch and baseline report. | COMPLETE — backup export, actual restore and isolated baseline verified |
| P02 Database | Reviewed compatible migration, payment_methods stable IDs and box FK, secure versioned RPC/RBAC/audit, validation/locking, server course aggregation, demo seed/cleanup plan, pre/postflight and rollback tests. | COMPLETE — approved migration 20261217093245 applied and postflight verified |
| P03 Cash boxes | Add/edit name/owner/archive/restore/safe unused-only removal, retain history and transfers, two initial active boxes, resolve legacy dependencies safely. | DEPLOYED — isolated browser tests and live seed verified |
| P04 Methods | UI add/edit/reassign/archive/restore/safe unused-only removal, five exact initial methods, dynamic box/method additions, permission and localization checks. | DEPLOYED — five routes verified live; isolated management tests passed |
| P05 Integration | PaymentForm, QuickEnrollModal, history, filters, receipts, Excel, ledger, void/reversal, audit; server enforces automatic routing and preserves historical records. | DEPLOYED — searchable student/course dropdowns, all enrollment pages loaded; browser 15/15; live authenticated smoke test outstanding |
| P06 Dashboard | Dynamic per-course student counts and separate financial cards, EGP/USD split, correct totals beyond 500, role visibility, responsive existing design. | DEPLOYED — per-course breakdown foregrounded; expected/paid/remaining retained by currency; browser 15/15 |
| P07 QA and release | All acceptance tests, migration rehearsal, approved preview/live verification, documentation and rollback; no unverified release claims. | RELEASE VERIFIED — main merged and Preview deployed; owner authenticated browser smoke test outstanding |

### Technical guardrails
- Stable method ID/name/cash_box_id/active state/audit fields and suitable unique constraints; choose exact SQL after real catalog inspection. Use safe SECURITY DEFINER search_path, explicit permission checks and narrow grants. No direct financial table writes from UI.
- Record original cash box and method identity plus historical label snapshot or equivalent immutable history. Changing a method mapping affects future payments only. Handle concurrent payment/archive/reassign, validation and duplicate-submit risks. Do not edit opening balance via rename.
- Course total = agreed enrollment costs; collected = effective non-voided payments; remaining = positive unpaid balance per eligible enrollment. Distinguish overpayments if present. Decide and document Completed/Dropped treatment before implementation; use explicit status policy. Never derive course revenue from treasury balance or mix currencies. Academy overall distinct students counted once; same student in two courses counted once per applicable course. Collection ratio must handle zero denominator.
- Preserve existing app design and bilingual support, permissions, loading/empty/error states, confirmations and accessible controls. No demo numbers in live UI.
- AGENTS.md requires explicit approval before hosted SQL, migration application, deploy, commit/push. Offline/mocked tests only for notifications; do not send real Telegram or invitations during QA.

## 5. Acceptance tests (all pending)
- [ ] Two active boxes + five exact methods and mapping; legacy options not selectable.
- [ ] Create third box, rename and owner edit without changing ID/balance.
- [ ] Archive/restore; inactive destinations blocked; dependency/nonzero balance handling; unsafe deletion rejected.
- [ ] Create/edit/reassign/archive/restore method; old transactions unaffected.
- [ ] Normal and quick-enrollment payment using each method; correct course/student/box, receipt and ledger.
- [ ] Unauthorized RPC, spoofed box, inactive method, invalid amount, concurrency and duplicate-submit checks.
- [ ] Void/reversal, expenses, transfers, payment filters, Excel, receipts, audit regression.
- [ ] CMA/System/new course, shared student, zero/partial/overpaid, active/completed/dropped, >500 enrollments, separate EGP/USD.
- [ ] Owner vs restricted role, anonymous access denied.
- [ ] Mobile/desktop, Arabic RTL/English, loading/error/empty states.
- [ ] npm run typecheck; npm run lint; npm run build; npm run test:telegram (offline); record actual counts and exit codes.
- [ ] Migration rehearsal on verified staging baseline, rollback and approved hosted pre/postflight.
- [ ] Verified preview/release target only when authorized; no production-ready claim without evidence.

## 6. Persistent handoff protocol
1. Read this file + existing docs and inspect actual branch/commits/PRs and user request before starting. Never treat historical claims as verified current state.
2. Give concise status with actual evidence, next phase and blockers. Execute only requested scope. Preserve unrelated changes.
3. For each phase record decisions, file paths, branch/HEAD, exact tests/results, migration version, local/hosted distinction, rollback, next step. Mark COMPLETE only after exit gate verified.
4. Distinguish LOCAL, COMMITTED, PUSHED, PREVIEW DEPLOYED, DB APPLIED and LIVE VERIFIED; no fabricated tests, SHAs or links.
5. Update this file in active branch before ending each work session. If user authorizes commit/push, include the memory update. Do not claim unmerged work is on main. If write access is missing, return handoff text and disclose not persisted. Inspect open PRs/feature branches in new sessions.
6. Maintain dated append-only log below; update phase ledger and latest checkpoint; add decision IDs for scope changes. Detailed plan/decision/changelog/migration/test/release notes can live in docs/ with links here. Do not overwrite history.

## 7. Latest checkpoint — FMV2-024
- Owner explicitly approved all FMV2-023 changes, documentation, merge and publishing to the existing Preview link.
- [PR #8](https://github.com/Ahmed77khaled/elmasry-academy-lms/pull/8) merged to main at `091e1267dd66535176b4be0228c703a142d9b01c`, 2026-12-17 21:58:01 UTC. Only approved UI, test and documentation files changed; no database migration, schema or live data mutations.
- [Cloudflare deployment 50167476799](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50167476799), job 154706440807: 11/11 workflow steps succeeded; typecheck, lint (zero errors; one pre-existing Fast Refresh warning), 12/12 Telegram helper tests, build and deployment. Deployment log at 21:58:55 UTC confirmed immutable URL https://026a71b6.elmasry-academy-lms.pages.dev/ and alias https://preview.elmasry-academy-lms.pages.dev/.
- Isolated Chromium 15/15 at tested functional commit 0614799bb2304be992e6f57a988d0f7fe801773a remains the regression evidence. No authenticated browser test on the actual deployed site; independent web fetch was unavailable. Owner should open the existing alias or immutable URL and verify the form and dashboard with their own account, without creating test payments unless authorized.
- Last read-only database check: one Upcoming and one Closed course, no Active courses. No status changes authorized or made. Cards appear when a course becomes Active.
- FM-D59: release confirmed by deployment logs; no additional migration, domain, Auth or hosting configuration changes. Record deployment in docs-only follow-up; do not redeploy unchanged application code.

### Previous checkpoint — FMV2-023
- User supplied payment-modal and dashboard screenshots and requested two searchable, selection-only fields: student first, then course; plus a clear per-active-course student and lifetime course-fee summary.
- Branch `feature/fmv2-searchable-payment-dashboard`, Functional code commit `0614799bb2304be992e6f57a988d0f7fe801773a`; first documentation commit `3869cc30db0dac75e2673b7a345be34239f40a54`; current branch HEAD `549eaffd0a9b073d029b1bf4ddd4abbb747902b5`. No database migration, live data mutation, payment write, merge or deployment in this follow-up.
- PaymentForm now uses two accessible searchable dropdowns. Student selection is from existing enrollments only; course options are restricted to the selected student's enrollments. Changing student clears the course, requiring explicit selection. Search is inside the dropdown; free-text values cannot be submitted. Keyboard navigation, Escape, outside click, empty/no-match states and RTL/mobile covered.
- PaymentForm loads all enrollment rows through `rbac_list_enrollments_v2` in 500-row pages, avoiding the former first-page-only cap. Browser fixture with 501 enrollments verified offsets 0 and 500 and selection of the last-page student.
- Dashboard course breakdown moved above general KPIs. Each active course card shows distinct enrolled students and agreed total / paid / remaining, EGP and USD separately. Overall academy unique-student total remains separate and counted once; a student enrolled in multiple courses counts once in each relevant course card. Labels clarified to “Paid”.
- [Frontend CI 50163793329](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50163793329) succeeded: typecheck, lint, Telegram tests and build. One pre-existing Fast Refresh warning remains in `src/components/PaymentRecoveryDialog.tsx` line 8; zero lint errors.
- [Isolated Chromium QA 50163793349](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50163793349) passed 15/15, including owner/operational/finance-only dashboard permissions, course totals, desktop/mobile RTL selectors, 501-row pagination, payment retry/recovery, cash-box/method workflows, receipts and safe-removal regressions. No external network calls in browser fixture.
- Last read-only live state had zero active courses (one Upcoming, one Closed); no course status changed. Thus course cards will show the no-active-courses state until a course is Active. No hosted data was altered.
- FM-D58: explicit student then course selection; all enrollment pages searchable; per-active-course totals prominent; preserve overall unique academy count. Next: review PR and obtain approval before merging/deploying to existing Preview. No live smoke-test payment.

### Previous checkpoint — FMV2-022
- Owner-approved release merged through [PR #6](https://github.com/Ahmed77khaled/elmasry-academy-lms/pull/6), merge commit 26e831820244b19b9832e39284cf717abb332d50.
- [Cloudflare deployment run 50021857428](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50021857428) succeeded: install, type-check, lint, notification tests, build and deploy. Existing active site: https://preview.elmasry-academy-lms.pages.dev/ ; immutable deployment: https://64afcca8.elmasry-academy-lms.pages.dev/. No new domain, Auth redirect or hosting configuration changed. Existing workflow intentionally deploys the Preview alias, not the production alias.
- [Telegram outbox contract run 50021857593](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50021857593) passed including migration contract and concurrent claims. Actual restore/rehearsal run 50017781556 passed 7/7.
- Live read-only owner-role RPC acceptance passed: five payment options, five management methods; zero active courses and zero operational/finance dashboard rows as expected. Existing courses are one Upcoming and one Closed, deliberately unchanged. Eleven new FMV2 endpoints verified authenticated EXECUTE and no anon EXECUTE. First dashboard assertion incorrectly expected nonempty results; corrected to actual Active count.
- Fresh live read-only postflight on 2026-12-17: 2 active boxes, 5 active methods, 0 payments/expenses/transfers, 5 students, 2 courses, 5 enrollments, 3 admins, no pending outbox, dispatcher active. No changes in this follow-up.
- Security advisor warnings remain (anonymous academy logo function, leaked-password protection disabled, authenticated SECURITY DEFINER RPCs); not evidence by themselves of an authorization bypass. No unrelated security settings changed.
- FM-D57: scoped database + existing Preview release verified. Owner authenticated browser smoke test remains. Browser connector cannot access this mobile session; no actual browser sign-in or live test payment performed. Never request password or create test transactions in production without approval. Existing course cards appear when a course is Active.
- Encrypted ZIP delivered in prior chat, retain privately with passphrase stored separately. Do not rerun applied migration. Documentation-only follow-up through protected-main PR. No functional code changes.

### Previous checkpoint — FMV2-021
- Owner explicitly approved live cleanup and coordinated deployment. Verified encrypted backup artifact 17092867781 and downloaded ciphertext ZIP; digest matched GitHub SHA256. Owner can retain privately; no plaintext or secret exposed.
- Hosting/build preflight [50021229797](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50021229797) success 12/12 workflow steps; existing TrainerPro URL, actual build, typecheck/lint/Telegram tests, Cloudflare project and existing Preview endpoint verified. Cloudflare production branch main, no custom domains; existing delivery workflow deploys preview, not the production alias.
- Release commit 934d215a92612d6f0c4d99e113d40813f392df25 assembled exact passed rehearsal modules, replacing final rollback with commit. Paused existing Telegram cron job 1; verified 0 running jobs and 0 pending outbox. Applied production migration version 20261217093245 fmv2_financial_management_v2_release, success. Exact applied SQL saved in supabase/migrations/20261217093245_fmv2_financial_management_v2_release.sql. No legacy migrations replayed.
- Postflight: 0 payments/expenses/transfers; 2 active boxes, 3 archived, 5 exact active methods and routes; 5 students, 2 courses, 5 enrollments, 3 admins and 3 auth users preserved; 18 public RLS tables; anon legacy list and authenticated legacy payment v2 denied, v3 granted. Audit and outbox history 31 to 34, maintenance events suppressed, pending 0. Cron re-enabled and verified active. FM-D56: authorized scoped live database cutover complete.
- Frontend deployment and actual hosted acceptance remain pending. Do not rerun migration. Next merge reviewed feature branch to main and verify existing Cloudflare Preview deployment; no custom hostname/redirect change.

### Previous checkpoint — FMV2-020I
- [Run 50017781556](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50017781556), job 154183178903, success 7/7 workflow steps. Verified all archive COPY counts and actual restored-baseline release candidate postflight/rollback including exact reviewed demo ID scope. FM-D55: restore/rehearsal gate passed. [Report](docs/FMV2_020F_RESTORE_REPORT.md).
- Remaining: owner privately retain encrypted artifact before expiry; final production migration review, fresh read-only baseline, maintenance/dispatcher isolation, explicit production authorization, coordinated frontend cutover and actual hosted acceptance. No production mutation, main merge or deployment.

### Previous checkpoint — FMV2-020H
- Actual archive restore and baseline checks PASS in run 50017410172 job 154181947941 after local-only managed schema additive compatibility (83e110fce21b70be9bad1eccd28ecb66bfbc986b). Overall job failed on post-restore shell quoting; corrected in 04dfe2f6ecfb8dc502f52b5f3f6876c319ddcd34, [retry 50017781556](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50017781556). SQL contract run 50017410182 passed.
- Exact demo identity scope guard in d4985b9864f31c1169ec32c3f304512afe3585a9, SHA256 fingerprints of approved row ID sets checked under locks, no raw IDs. FM-D54: preserve archive and align isolated managed schema, verify all COPY counts before rollback rehearsal. [Report](docs/FMV2_020F_RESTORE_REPORT.md).
- No hosted production modifications or deployment. Full COPY verification and release rehearsal not yet confirmed. Owner private retention of encrypted artifact required before expiry; coordinate final migration and hosted acceptance afterward.

### Previous checkpoint — FMV2-020G
- Prior restore failed roles.sql line 13 SQLSTATE 42501. Commit 68b965811f9c2f2b26b67af5bf25a3c8a1580d72 uses verified local supabase_admin superuser after network isolation; preserves entire archive, corrects stdin via docker exec -i, runs exact rollback-only release candidate and checks original baseline afterward.
- [Run 50006454335](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50006454335), job 154145054837: download and CLI installation passed, restore/rehearsal not yet confirmed. FM-D53: local bootstrap privilege only; no skipped roles. [Report](docs/FMV2_020F_RESTORE_REPORT.md).
- Cloudflare workflow on main pushes deploys preview branch, actual production hosting still needs verification. No main push, production migration, deletion or deploy. Next: verify run logs, backup retained privately, final migration review and coordinated release.

### Previous checkpoint — FMV2-020F
- Actual encrypted archive downloaded, decrypted and checksums verified; local disposable Supabase network isolation passed. First restore run 50005583877 failed SQL import, fix 4b98f79438d134cdbffd1dfaeaa3a555ef2f7fe3 and [retry 50005942009](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50005942009). Retry job 154143326095: completed, failure. PASS actual archive decryption and checksums; PASS local database network isolation; Actual archive restore failed; no production changes.; Restore diagnostic: roles 13 SQLSTATE 42501
- Offline release candidate assembler scripts/fmv2-assemble-release.sh added in b8939c8d3aedc9fb8ccc375dec6861fd1ab075a2; review-only rollback, not production migration; actual baseline rehearsal pending. FM-D52 actual backup restore in isolated DB before release. [Report](docs/FMV2_020F_RESTORE_REPORT.md).
- Production read-only inventory unchanged. No production writes or deployment. Next: resolve restore retry, retain backup privately before expiry, verify actual release rehearsal and hosted acceptance; then authorized coordinated cutover.

### Previous checkpoint — FMV2-020E
- Production encrypted backup run 50004979482 job 154140120390 completed success 7/7 steps. Logs verified roles/schema/data exports, encryption round-trip/checksums, temporary workspace cleanup. Artifact 17092867781, 48762 bytes, expires 2026-12-18 07:56:27 UTC. [Run](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50004979482).
- Owner download/secure retention and actual restore verification remain open; prior fixture restore is separate. [Runbook](docs/FMV2_020B_ENCRYPTED_BACKUP_RUNBOOK.md). No production SQL mutation or deployment. Next verify restore, review and approve final production migration/cleanup and coordinated frontend cutover, hosted acceptance.

### Previous checkpoint — FMV2-020D
- Owner confirmed corrected secret and removal of obsolete URI secret. Regression fixture run 50004325686 passed. Request commit 50b7c969be3ab1ff2ba8d9d1ee074638c12b745e; [production run 50004979482](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50004979482), job 154140120390. CLI setup passed, export in progress at checkpoint.
- Next verify production job logs and encrypted artifact, owner download into private storage, isolated restore evidence. [Runbook](docs/FMV2_020B_ENCRYPTED_BACKUP_RUNBOOK.md). No production modification or deployment, backup gate remains open until verified.

### Previous checkpoint — FMV2-020C
- Owner configured branch-restricted fmv2-backup environment and both original secrets, confirmed no current platform users/writes and demo financial data. Authorized export only. Request commit b44d6970dca3629d52b40b809229d60be1a8d0f6, [run 50004124855](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50004124855) production job 154137277700 failed in urllib URI validation (invalid bracket syntax) before database connection; upload skipped. No backup or production write.
- Fix commit 93311a427f2ac4b9d6fe792b6d4bac28522dceec: production runner constructs connection URI from raw FMV2_DB_PASSWORD secret, pins verified session-pooler hostname/user/port and percent-encodes password; sanitized fixture parser. FM-D51: avoid mobile URI composition and secret-bearing parse errors. Existing FMV2_BACKUP_PASSPHRASE unchanged. [Runbook](docs/FMV2_020B_ENCRYPTED_BACKUP_RUNBOOK.md).
- Next: owner add FMV2_DB_PASSWORD (only raw DB password, no URI, no added brackets), remove obsolete FMV2_DB_URL; verify fixture regression and retry deliberate export. No production backup/restore evidence, migration, cleanup, merge or deploy yet.

### Previous checkpoint — FMV2-020B
- User approved GitHub Actions backup from mobile without paid upgrade. Added branch-only workflow .github/workflows/fmv2-encrypted-backup.yml and scripts/fmv2-encrypted-backup.sh. CLI pinned 2.122.1, roles/schema/data export, AES256 GPG encryption, archive byte round-trip/checksums, temporary cleanup, encrypted-only one-day artifact. No production export until exact request commit and owner environment secrets. 
- Initial YAML validation failure fixed at 052431d70b5fd9e4e9e886368edf388415638e33. [Run 50001773080](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50001773080) fixture job 154129552586 success 8/8 steps, CLI exports and fixture restore 2/2 rows, encryption round-trip verified in logs; production job skipped.
- FM-D50: owner-created restricted fmv2-backup environment, secrets FMV2_DB_URL and FMV2_BACKUP_PASSPHRASE (strong random >=32 chars; no values in chat/repo). [Runbook](docs/FMV2_020B_ENCRYPTED_BACKUP_RUNBOOK.md). Next: owner adds both secrets from mobile and confirms write quiescence; explicit request marker, verify encrypted artifact, restore actual backup on isolated compatible Supabase, complete release gates. Three separate dump snapshots require quiescence. No live backup, production SQL mutation, main merge or deployment.

### Previous checkpoint — FMV2-020A
- Read-only production counts confirmed 5 payments, 2 expenses, 2 transfers, 3 zero-opening boxes; no incoming movement FK/TRUNCATE trigger; outbox sent only at inspection. No production writes.
- Commit ce8f7b19e751cc07f035acf0d80ed231c2a5f1b6 adds guarded scoped cleanup, maintenance outbox isolation and CI rehearsal using inspected actual movement/notification guard bodies. [SQL CI 50000371334](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50000371334), job 154124919293, success 10/10 steps, 12 prior contract blocks, cleanup/seed/cutover/notification isolation and rollback, committed synthetic rehearsal, concurrency 3/3 verified. FM-D49: no CASCADE, no identity reset, preserve audit, suppress maintenance-only deliveries.
- [Release candidate report](docs/FMV2_020A_RELEASE_CANDIDATE_REPORT.md) includes owner-controlled CLI backup and restore procedure. Free plan, no connector full backup/export tool. NO-GO until verified backup/restore, exact reviewed cleanup scope and maintenance isolation, final migration review, hosted frontend/login acceptance and explicit production approval. Never put backups or credentials in repo/chat.
- P01/P02/P07 open. No production mutation, main merge or deployment. Next action is verified secure backup, not another synthetic test cycle.

### Previous checkpoint — FMV2-019
- Hosted staging SQL acceptance returned "12/12 PASS; all test rows rolled back" from P03_staging_rollback_acceptance.sql. Actual installed RPCs tested routing, currencies, course aggregates, idempotency, overpayment, recovery/seals/cross-actor denial, history, safe deletion, void and unauthenticated denial. Existing staging records preserved; receipt sequence may advance.
- FM-D48: hosted rollback acceptance without overwriting staging history. [Report](docs/FMV2_019_STAGING_ACCEPTANCE_REPORT.md). Privileged SQL with simulated JWT subjects, not actual browser/API/login E2E. Prior browser mock 12/12 and synthetic concurrency 3/3 separate.
- Next FMV2-020 release preparation: backup/restore evidence, exact cleanup/seed/cutover plan and approval, audit/grants/parity review, hosted frontend acceptance. P01/P02/P07 open. No production mutation or deployment.

### Previous checkpoint — FMV2-018B
- Staging exact inventory corrected prior estimates: existing payments and nonzero opening balances, preserve them. Applied baseline alignment 20261217070738 and additive FMV2 installation 20261217070843 only on staging. Added branding/missing functions, student masking and 11 new RPCs; verified 18 RLS tables, zero anon new RPC execution, old payments retained, zero methods. No seed, cleanup, or legacy cutover.
- FM-D47: exact counts override estimates, preserve staging records, do not zero opening balances or delete history. [Report](docs/FMV2_018B_STAGING_INSTALL_REPORT.md).
- Next: staging rollback-only synthetic acceptance, notification isolation, remaining semantic/grant/audit review, secure production backup, approved cleanup/seed/cutover. No production changes or deployment. P01/P02/P07 open.

### Previous checkpoint — FMV2-018
- Applied staging-only security migration fmv2_staging_security_alignment (20261217070247); source docs/fmv2-drafts/P03_staging_security_alignment.sql. Enabled eight RLS tables, restricted excess grants on 61 functions. Verified 16/16 RLS, zero direct public table grants to anon/authenticated and zero anon executable rbac/private functions. TrainerPro untouched.
- Detailed parity review: 81/78 public/private functions, three missing, eight normalized-text differences (some comments only). Missing academy_branding; student field masking, active-admin checks and USD protection require review. FM-D46: never weaken staging security for parity. [Report](docs/FMV2_018_STAGING_ALIGNMENT_REPORT.md).
- Partial FMV2-018: feature migration and cleanup not yet executed; backup unverified. Next complete parity and synthetic identities/RBAC, guarded feature rehearsal, integrated acceptance. No production mutation or deployment.

### Previous checkpoint — FMV2-017
- Staging ACTIVE_HEALTHY. Read-only parity: 15/14 selected tables, 134/130 columns, 71/68 constraints, 64/64 routines with differing fingerprints; 8 policies and 13 triggers matching. Missing academy_branding, staging migration ledger and listed public tables empty.
- Eight staging tables RLS disabled; effective direct table SELECT/INSERT/UPDATE/DELETE denied to anon/authenticated on both environments. No verified direct exposure. Production all 17 public tables RLS enabled. Review column/routine grants.
- Production movement immutability confirmed; demo counts 5/2/2, zero opening balances, no incoming movement FK or TRUNCATE trigger found. No cleanup applied; backup unverified.
- FM-D45: refuse final migration until staging parity and backup gates. [Report](docs/FMV2_017_STAGING_VALIDATION_REPORT.md), [parity query](supabase/verification/fmv2_schema_parity_readonly.sql).
- Next FMV2-018: reviewed staging parity patch, secure backup/restore verification, guarded cleanup rehearsal against real schema. P01/P02/P07 open. No hosted SQL mutation, main merge or deployment.

### Previous checkpoint — FMV2-016
- Confirmed organization Free plan and existing trainerpro-phase0-staging INACTIVE; restore_project returned success=true under continuation approval. Last observed COMING_UP; no DB query or migration to staging yet. No new project, paid plan upgrade or production restore. Billing not independently verified beyond plan and existing project restore. TrainerPro unchanged. Staging restoration is not a current production backup.
- Commit 7b48000cd63b26d6d5233c952328800404a086a7 adds committed release rehearsal, postflight and independent-session payment concurrency scripts guarded to loopback synthetic fmv2_ci only. [SQL CI 49995830926](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49995830926), job 154110123667, completed success, 9/9 workflow steps, 12 named rollback blocks, committed postflight and concurrency 3/3 verified in logs.
- FM-D43 restore existing free staging without upgrade; FM-D44 committed synthetic rehearsal and independent sessions before release. [Report](docs/FMV2_016_RELEASE_READINESS_REPORT.md).
- Next: check staging ACTIVE_HEALTHY, inspect schema parity read-only, verify secure current TrainerPro backup and actual triggers/audit/cleanup, then rehearse reviewed final migration on staging. No hosted SQL mutation, final migration, main merge or deployment. Actual financial config concurrency and backup remain pending.

### Previous checkpoint — FMV2-015
- Implemented tab-scoped payment recovery (opaque request UUID only), server reconciliation and irreversible absent-request seal under shared advisory request lock. Normal and quick enrollment payment forms prompt review after reload/reopen; recorded/voided/sealed outcomes, no automatic resubmission. No sensitive payment payload stored. FM-D41 opaque token; FM-D42 server-authoritative reconciliation and seal.
- Tested commit 08f28b4010bacfbb4836830b27f371fb186236f7. [SQL CI 49995041668](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49995041668) success 12 named assertion blocks and rollback; [frontend CI 49995041726](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49995041726) success 10/10 reported steps, Telegram 12/12, typecheck/lint/build; [browser CI 49995041721](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49995041721) success 12/12, including payment-reload-recovery and quick-reload-seal. Logs verified.
- [FMV2-015 report](docs/FMV2_015_PAYMENT_RECOVERY_REPORT.md). sessionStorage scope is same tab, not cross-tab/device or guaranteed after closing browser; creation confirmation for student/enrollment still non-atomic. Multi-session concurrency and two payment-enabled actor tests, seal retention, real audit/trigger validation remain pending.
- P01/P02/P07 remain open. Existing staging inactive (restore capability available, not executed), backup unverified. Next: verify actual backup, obtain approval to reactivate existing staging if billing acceptable, compare real schema/ledger/grants/triggers, rehearse reviewed migration and scoped cleanup, concurrent and integrated acceptance tests. No hosted database changes, main merge, paid resources or deployment.

### Previous checkpoint — FMV2-014
- Implemented owner-only permanent removal for archived zero-opening-balance cash boxes with no movement/method references and inactive methods never used by any payment, including voids. SQL guard retains identity, creator and opening balance protections; no trigger disabling. UI confirmation and error feedback. FM-D40: retain any historical/referenced item; archive/disable before removal.
- Tested commit b2e88fdc9a2bb8065d4b94e24aa709880db5914f. [SQL CI 49992579996](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49992579996) success, ten named assertion blocks and rollback verified; [frontend CI 49992580058](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49992580058) success, Telegram 12/12, typecheck/lint/build; [browser regression 49992579988](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49992579988) success 9/9. Added dedicated removal UI scenario in commit 039d2794c0f88ba0aac43647a56eab0d489701d0; [expanded browser run 49992707185](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49992707185) completed successfully, job 154099938455; logs confirm 10/10 including safe-removal-ui.
- [FMV2-014 report](docs/FMV2_014_SAFE_REMOVAL_REPORT.md). Read-only Supabase inventory: TrainerPro active, old staging INACTIVE, no dev branches. Backup not verified; no restore or paid resources created.
- P01/P02 and P07 still open; real-schema staging/migration/cleanup/audit/concurrency and full release tests pending. P03/P04 safe removal source implemented, synthetic SQL tested; P05 durable cross-reload payment recovery remains open. Next: durable recovery and real-schema staging/backup gate. No hosted database changes, main merge, or deployment.

### Previous checkpoint — FMV2-013
- P07 started. Added tests/fmv2-browser harness and branch-only browser CI using actual React pages/forms with synthetic mocked APIs, auth/locale, blocked external requests; no production test credentials or deployed services.
- Verified [browser CI 49991593261](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49991593261) 8/8 on commit 29398d5cc7d1fedc99ba347d8a04992e17cb357d. Fixed ReceiptModal and StudentDetailsPage to preserve custom method labels verbatim, commit 94b8dc4e5995b097c842bbe03a4cb16373fdb33b; verified expanded [browser CI 49991801028](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49991801028) 9/9, job 154096983737, screenshot artifact upload. Logs inspected.
- Latest [frontend CI 49991801064](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49991801064) success 10/10 workflow steps, Telegram 12/12, typecheck/lint/build passed. [QA report](docs/FMV2_013_BROWSER_QA_REPORT.md), updated commit e01e0181f3bb536573013e1fb6e52b344c4cfc03.
- FM-D38: isolated browser scenarios with network guard. FM-D39: preserve custom historical method labels. Covered dashboard owner/operational/finance/RTL mobile, box rename/method add-disable, reader gate, payment retry, quick-enrollment recovery and receipt label. Mocked backend, no full real-schema E2E or manual screenshot review.
- P01/P02 remain open; P03–P06 acceptance still incomplete, P07 started. Next: safe unused-only removal and durable payment recovery, verify backup/real-schema staging, finalize and rehearse migration/cleanup/audit/concurrency, validate actual integrated release. No hosted DB changes, main merge or deployment.

### Previous checkpoint — FMV2-012
- P06 implementation: DashboardPage now uses separate operational and finance aggregate RPCs; CourseDashboardCards renders dynamic course cards by UUID with active enrollment counts, EGP/USD expected/collected/remaining, ratio and overpayment. General student count separate; cash box and recent transactions sections preserved.
- Tested commit e29d5adea4b10c12eca7522158267c11b9919366. Frontend CI [49990853161](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49990853161) success, 10/10 steps, Telegram 12/12; typecheck/lint/build passed. No browser or hosted calls. Prior synthetic aggregate SQL verification remains applicable.
- [FMV2-012 report](docs/FMV2_012_COURSE_DASHBOARD_REPORT.md), commit a0c9939806f8d05c1532cfe49f87ed8b238a55e2.
- FM-D37: independent per-course cards with server aggregates, separate operational/finance permissions and currencies; failed queries show errors rather than fake zeros. Dashboard enrollment cap removed; very large course catalog/API row cap and recent transaction list cap remain separate concerns.
- P01/P02 open; P03–P06 source implemented, acceptance pending. Next P07 integrated browser/mobile/role and workflow tests with isolated/mock backend, resolve backup/staging/final migration/cleanup/audit/concurrency/safe removal and payment recovery gates. No hosted data/schema changes, deploy, or main merge.

### Previous checkpoint — FMV2-011
- P05 source implementation: PaymentForm and QuickEnrollModal now load dynamic payment options and call rbac_record_payment_v3, with server-selected treasury and shared request UUID helper. Quick enrollment has a separate initial-payment retry screen after acknowledged enrollment. PaymentsPage filter based on loaded historical labels; custom names preserved in display/export.
- Tested commit 42eea49c598823c141cd1df57a3e1f7355c7528a. Frontend CI [49990264708](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49990264708) success, 10/10 steps, Telegram 12/12; typecheck/lint/build passed. No browser or hosted calls.
- [FMV2-011 report](docs/FMV2_011_PAYMENT_INTEGRATION_REPORT.md), commit f3f69a509295a4debf55442b5a2bf52935cf1831.
- FM-D35: explicit method UUID, treasury resolved on backend. FM-D36: session-scoped frozen payment retry and partial quick enrollment recovery. Request ID not durable across reload/close; history reconciliation required. Existing 500-row list caps and lost student/enrollment confirmation risks remain; receipt/ledger review pending.
- P01/P02 open, P03/P04/P05 implementation started. No hosted data/schema changes/deployment. Next P06: separate course cards via dashboard aggregate RPCs, then end-to-end tests. Backup/staging/final migration, browser, concurrency, audit and safe removal gates pending.

### Previous checkpoint — FMV2-010
- P04 management section implemented within CashBoxesPage, owner-only after authorization readiness. Dynamic list/add/edit/reassign/disable/restore via new RPCs; bilingual labels and typed method model.
- Tested commit 77c0ce6600b3a60f8f088af67a6a997105d0690f. Frontend CI 49989523737 passed (10/10 steps, Telegram 12/12, typecheck/lint/build). No browser or hosted RPC test.
- [FMV2-010 report](docs/FMV2_010_PAYMENT_METHODS_UI_REPORT.md), commit 21e8a6262c38ce3a14fabb9755d4e6ec2c0a0d85.
- FM-D34: payment methods section inside cash boxes page; owner-only; active state in edit dialog. No hard deletion.
- P01/P02 still open, P03/P04 started. No hosted data/schema changes or deployment. Next P05: migrate PaymentForm, QuickEnrollModal and payment history/filter/export to dynamic methods and v3, preserve receipts and safe retry. Backup/staging and browser/role tests pending.

### Previous checkpoint — FMV2-009
- Cash box edit, archive and restore UI implemented on development branch. Existing creation, transfer and ledger retained.
- Tested commit 221f98b4056ea1968baaeeeafdb661314e8690fe. Frontend run 49988717026 passed (10/10 steps, Telegram 12/12); SQL run 49988716985 passed (7/7 steps, eight assertion blocks, rollback verified). Synthetic cleanup only.
- [Detailed FMV2-009 report](docs/FMV2_009_CLEAN_START_UI_REPORT.md).
- P01/P02 remain open; P03 started. No hosted database changes or deployment. Backup/staging, final migration, browser and actual concurrency checks remain pending. Next: P04 payment method management UI.

### Previous checkpoint — FMV2-008
- 2026-12-17: P01 IN PROGRESS; P02 expanded disposable PostgreSQL rehearsal PASS; completed phases 0/7. Branch feature/financial-management-v2. No hosted changes or deployment.
- Prior verified [SQL run 49986755416](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49986755416), [frontend baseline 49987138466](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49987138466), 10/10 workflow steps, Telegram 12/12. Existing UI baseline only. [P01 frontend report](docs/FMV2_P01_FRONTEND_BASELINE_REPORT.md).
- [P02 design](docs/FMV2_P02_DATABASE_DESIGN.md), [live catalog](docs/FMV2_P01_LIVE_CATALOG.md), [cutover review](docs/FMV2_P02_CUTOVER_REVIEW.md), [schema](docs/fmv2-drafts/P02_schema_prototype.sql), [management](docs/fmv2-drafts/P02_management_prototype.sql), [seed](docs/fmv2-drafts/P02_seed_and_assertions.sql), [cutover](docs/fmv2-drafts/P02_cutover_prototype.sql).
- NEW VERIFIED [SQL run 49988058824](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49988058824), job 154084786956, tested commit 797a9d0c2059b8549cd2f4d2f674a6840181243e: 7/7 workflow steps, seven explicit assertion blocks passed; final rollback and absence of new table verified in logs. [Report](docs/FMV2_P02_CUTOVER_TEST_REPORT.md) commit 12d75fd2462e0e1a4e8bce7fc0785250be07dff4.
- Added [protection module](docs/fmv2-drafts/P02_protection_prototype.sql) and [cutover assertions](docs/fmv2-drafts/P02_cutover_assertions.sql), extended synthetic fixture and CI. Verified duplicate active box names rejected, USD opening balance immutable, required method/request IDs, legacy payment/archive execution blocked, authenticated read retained, archived-box void refused and active-box void updates totals. Mock helper behavior only; no actual concurrent sessions tested.
- FM-D30 proposed: restore archived box before voiding; coordinate enrollment and cash-box row locks. FM-D31 independent USD opening-balance protection. Existing hosted triggers untouched.
- Read-only hosted metadata: no FK referencing the three movement tables; listed enabled triggers none ON TRUNCATE. Does not establish cleanup safety; indirect dependencies, audit/outbox and real immutability helper semantics still need verification.
- FM-D18 demo cleanup policy remains. No verified backup or real-schema staging, no cleanup rehearsal yet, UI unchanged, audit integration and concurrency tests pending. No claim of production readiness.
- Next exact step: prepare scoped demo-cleanup rehearsal with explicit row counts, nonfinancial preservation and rollback; verify backup/staging and actual hosted trigger/helper semantics, then implement new UI on feature branch. No hosted changes before reviewed final migration and explicit approval.

## 8. Progress and decision log
| Date | ID | Event |
|---|---|---|
| 2026-12-17 | FMV2-000 | Reviewed main source, approved seven-phase scope and demo data policy; P01 pending. |
| 2026-12-17 | FMV2-DOC | Project memory and resume prompt prepared; main requires PR, documentation branch created. No app/DB modifications. |

| 2026-12-17 | FMV2-001 | Created feature branch, verified main HEAD and CI, prepared read-only preflight and baseline report; P01 remains in progress due to live access and local DNS blockers. |

| 2026-12-17 | FMV2-002 | Connected Supabase; read-only live schema, constraints, grants, triggers, migration ledger and legacy dependencies verified; security finding documented; backup/staging and fresh tests pending. |

| 2026-12-17 | FMV2-003 / FM-D18 | User explicitly confirmed no real transactions; platform not launched; all existing values are demo and may be modified. Updated clean-start design; no DB mutations or new tests. |

| 2026-12-17 | FMV2-004 | Reviewed live function definitions and permission catalog; saved P02 SQL prototype and cleanup runbook; no hosted writes, no rehearsal; P01 open. |

| 2026-12-17 | FMV2-005 | Added treasury/method management RPC draft and guarded two-box/five-method seed with assertions; checked live permission functions read-only. No tests executed or hosted changes. |

| 2026-12-17 | FMV2-006 / FM-D26 | Created disposable PostgreSQL 17 CI workflow, synthetic fixture and assertions; verified run 49986755416 success and rollback in job logs. P01/P02 remain open; no hosted changes. |

| 2026-12-17 | FMV2-007 / FM-D27–29 | Verified frontend baseline CI 49987138466 (10/10 steps, 12/12 Telegram); inspected live legacy financial RPCs read-only; saved guarded untested cutover draft and report. No hosted changes. |

| 2026-12-17 | FMV2-008 / FM-D30–31 | Expanded disposable SQL CI passed (run 49988058824); cutover guards, USD immutability and archived-box void behavior verified with synthetic fixtures. Read-only cleanup metadata inspected. No hosted writes. |

| 2026-12-17 | FMV2-009 / FM-D32–33 | Cash box UI foundation and synthetic cleanup rehearsal passed CI; see FMV2-009 report. |

| 2026-12-17 | FMV2-010 / FM-D34 | Payment method management UI implemented and compiled; CI 49989523737 passed. See report; no hosted changes. |

| 2026-12-17 | FMV2-011 / FM-D35–36 | Dynamic payment forms and history filter implemented; frontend CI 49990264708 passed. Session-scoped retry and partial enrollment recovery; no hosted changes. |

| 2026-12-17 | FMV2-012 / FM-D37 | Course dashboard cards and server aggregate integration implemented; frontend CI 49990853161 passed. No hosted changes. |

| 2026-12-17 | FMV2-013 / FM-D38–39 | Isolated Chromium 9/9 and frontend CI passed; fixed preservation of custom receipt/student history labels. See QA report; no hosted changes. |

| 2026-12-17 | FMV2-014 / FM-D40 | Safe unused-only deletion SQL/UI implemented, SQL 10 assertion blocks and frontend CI passed, browser regression 9/9. Expanded browser 10/10 passed; staging inactive. No hosted changes. |

| 2026-12-17 | FMV2-015 / FM-D41–42 | Same-tab payment recovery and server seal implemented; SQL 12 assertion blocks, browser 12/12, frontend CI passed. Backup/staging remain open; no hosted changes. |

| 2026-12-17 | FMV2-016 / FM-D43–44 | Existing free staging restore accepted (COMING_UP); committed synthetic release and independent payment concurrency 3/3 passed. No TrainerPro changes. |

| 2026-12-17 | FMV2-017 / FM-D45 | Staging active, read-only parity/security drift identified, backup pending; no hosted writes. |

| 2026-12-17 | FMV2-018 / FM-D46 | Staging-only security migration applied; 16/16 RLS and 61 function grant restrictions verified. Feature migration and backup pending. |

| 2026-12-17 | FMV2-018B / FM-D47 | Staging baseline and additive install verified; 11 new RPCs, 18 RLS tables; old payments preserved; seed/cutover pending. |

| 2026-12-17 | FMV2-019 / FM-D48 | Actual staging SQL acceptance 12/12 and rollback verified; backup, final seed/cutover and hosted frontend acceptance pending. |

| 2026-12-17 | FMV2-020A / FM-D49 | Guarded cleanup/seed/cutover and notification isolation rehearsal passed. Production backup/restore hard gate; no hosted production changes. |

| 2026-12-17 | FMV2-020B / FM-D50 | Encrypted GitHub Actions backup prepared and fixture export/restore/encryption passed. Production export skipped, owner environment secrets and restore gate pending. |

| 2026-12-17 | FMV2-020C / FM-D51 | First authorized export failed before connection; raw password secret composition fix pushed. Owner secret update and verified export pending. |

| 2026-12-17 | FMV2-023 / FM-D58 | Searchable student/course dropdowns, paginated enrollment choices, per-active-course dashboard prominence; frontend CI success and Chromium 15/15; feature branch only, no live data changes or deployment. |

| 2026-12-17 | FMV2-024 / FM-D59 | Owner approved PR #8; merged to main, Cloudflare Preview deployed successfully, 12/12 notification tests and all build/deploy steps passed; no database changes; authenticated browser verification outstanding. |

### Template for every subsequent checkpoint
- Date / session / phase:
- User request / decision IDs:
- Starting and ending branch/HEAD:
- Actual changed paths:
- Migration/data operation, authorization and local vs hosted:
- Verification commands / counts / outputs:
- Real commit/PR/deployment links:
- Risks, blockers, rollback:
- Next exact step:
