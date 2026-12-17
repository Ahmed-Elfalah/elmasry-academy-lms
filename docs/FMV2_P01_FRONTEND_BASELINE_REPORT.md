# FMV2-007 — Frontend baseline CI
Date: 2026-12-17 | PASS | No deployment
- Workflow: [.github/workflows/fmv2-frontend.yml](../.github/workflows/fmv2-frontend.yml)
- Tested commit e9732db8bb9206b7356fffef113a0f2b7bfe9402.
- [Actions run 49987138466](https://github.com/Ahmed77khaled/elmasry-academy-lms/actions/runs/49987138466), job 154081780127, success, all 10 reported steps completed successfully.
- npm ci, TypeScript typecheck, ESLint, Telegram offline tests and Vite build passed. Telegram TAP output: 12 tests, 12 pass, 0 fail/cancelled/skipped. Build output: built in 445 ms. npm reported ESLint 9.39.5 deprecation warning; track dependency upgrade separately, not a lint failure.
- Node 22, inert fixture environment (example.invalid, fake key); no Supabase secrets or deploy commands. Test results represent the existing frontend baseline, not the new FMV2 UI (not implemented).
- Related [live RPC review](FMV2_P02_CUTOVER_REVIEW.md) and [cutover draft](fmv2-drafts/P02_cutover_prototype.sql) are not covered by this frontend run. No live modifications.
- Previous PostgreSQL synthetic run remains verified at its original commit; rerun and expand SQL tests for cutover changes before acceptance.
