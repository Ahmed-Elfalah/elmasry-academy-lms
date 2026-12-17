# FMV2-023 — Searchable payment selection and active-course dashboard
Date: 2026-12-17  
Branch: `feature/fmv2-searchable-payment-dashboard`  
Functional code commit: `0614799bb2304be992e6f57a988d0f7fe801773a`  
First documentation commit: `3869cc30db0dac75e2673b7a345be34239f40a54`  
Current branch HEAD: `549eaffd0a9b073d029b1bf4ddd4abbb747902b5`  
Status: implementation and isolated QA complete; owner-approved merge and Preview deployment succeeded. See release record below.

## 1. Payment registration form

Replaced the single subscription selector with two selection-only searchable dropdowns:

1. **Student name** — search and select an existing student with an enrollment.
2. **Course name** — search and select only from that student's existing enrollments.

Changing the student clears the course so a new explicit course choice is required. Search text is only a filter; it cannot be submitted as a student or course value. Course choices retain the remaining-balance hint. Search is available inside each dropdown, including when there are only one or two choices. Empty-course and no-match states are distinct. Keyboard navigation, Escape, outside-click closing, RTL and mobile layouts are covered.

The selector now loads all enrollments in 500-row pages through the existing `rbac_list_enrollments_v2` RPC. This removes the previous first-500-only search limitation without changing the database.

## 2. Dashboard

- Each active course has its own visible card before the general KPI row.
- Each course card shows distinct enrolled-student count.
- Financial values are course-lifetime totals for active enrollments: agreed total, paid, and remaining.
- EGP and USD stay separate; they are never added together.
- The academy-wide unique student count remains separate and counted once. A student enrolled in two courses counts once in each course's card.
- The paid label is clarified, while the existing role-specific data access and server aggregate RPCs are unchanged.

## 3. Verification

- [Frontend CI — run 50163793329](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50163793329): typecheck, lint, Telegram tests and production build all succeeded. One pre-existing Fast Refresh lint warning remains in `PaymentRecoveryDialog.tsx` line 8; no lint errors.
- [Chromium isolated browser QA — run 50163793349](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50163793349): **15/15 passed**.
- Covered owner, operational-only and finance-only dashboard permissions; per-course student/financial metrics; desktop and mobile RTL; student/course search; search results on page 2 after 500 enrollments; payment retry/recovery; quick-enrollment recovery; receipt labels; cash-box/payment-method management; safe removal.
- Browser tests used an isolated local mock and made no external network calls.

## 4. Safety and release boundary

- No Supabase schema or migration changes.
- No live student/course/payment data changed; no test payment was written.
- No course status was changed. Last read-only live check showed zero Active courses (one Upcoming, one Closed), so the course section correctly shows an empty state until a course becomes Active.
- No merge or deployment performed. After approval, merge will invoke the existing Cloudflare Preview deployment workflow; no custom domain or Auth redirect change is included.

Decision: **FM-D58** — explicit searchable student then course selection, complete enrollment pagination, prominent per-active-course totals, preserve the separate academy-wide unique student count.

## 5. Approved release — FMV2-024 / FM-D59

- [PR #8](https://github.com/Ahmed77khaled/elmasry-academy-lms/pull/8) merged to main at `091e1267dd66535176b4be0228c703a142d9b01c` after owner approval.
- [Deployment run 50167476799](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/50167476799): success, 11/11 workflow steps, 12/12 Telegram tests, zero lint errors (one pre-existing warning).
- Existing stable Preview alias: https://preview.elmasry-academy-lms.pages.dev/
- Immutable release URL: https://026a71b6.elmasry-academy-lms.pages.dev/
- Cloudflare deployment logs verified both URLs. Independent web fetch unavailable; authenticated owner browser acceptance remains outstanding. No test payments, database changes, course status changes or new hosting/domain configuration.
- Documentation-only follow-up does not require another deployment of identical application code.
