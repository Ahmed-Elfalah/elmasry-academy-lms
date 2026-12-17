#!/usr/bin/env bash
set -euo pipefail
test "${PGDATABASE:-}" = fmv2_ci
test "${PGHOST:-}" = 127.0.0.1
test "$(psql -X -Atc "select current_database() || ':' || (to_regprocedure('private.fixture_box_guard()') is not null)::text")" = fmv2_ci:true
d=docs/fmv2-drafts
{
 sed '/^ROLLBACK;$/d' "$d/P02_schema_prototype.sql"
 cat "$d/P02_management_prototype.sql"
 cat "$d/P04_ci_release_guard_fixture.sql"
 echo "SET LOCAL fmv2.release_reviewed='yes';"
 echo 'LOCK TABLE public.payments,public.expenses,public.cash_box_transfers,public.cash_boxes,public.payment_methods,public.telegram_notification_outbox,public.platform_audit_events IN ACCESS EXCLUSIVE MODE;'
 echo 'CREATE TEMP TABLE fmv2_preseed_outbox ON COMMIT DROP AS SELECT event_id FROM public.telegram_notification_outbox;'
 cat "$d/P04_release_cleanup_candidate.sql"
 cat "$d/P02_seed_and_assertions.sql"
 cat "$d/P04_release_notification_candidate.sql"
 cat "$d/P02_protection_prototype.sql"
 sed -e '/^BEGIN;$/d' -e '/^ROLLBACK;$/d' "$d/P02_cutover_prototype.sql"
 cat "$d/P02_removal_prototype.sql"
 cat "$d/P02_recovery_prototype.sql"
 cat "$d/P02_release_postflight.sql"
 echo "DO \$check\$ BEGIN IF (SELECT count(*) FROM public.telegram_notification_outbox WHERE status='sent')<>1 OR (SELECT count(*) FROM public.telegram_notification_outbox WHERE status='dead_letter')<>3 OR (SELECT count(*) FROM public.platform_audit_events)<>4 THEN RAISE EXCEPTION 'Outbox/audit preservation failure'; END IF; RAISE NOTICE 'FMV2 scoped maintenance cleanup, seed, cutover and notification isolation passed'; END; \$check\$;"
 echo 'ROLLBACK;'
} >/tmp/fmv2-final-candidate.sql
psql -X -v ON_ERROR_STOP=1 -f /tmp/fmv2-final-candidate.sql
test "$(psql -X -Atc "select to_regclass('public.payment_methods') is null and to_regclass('public.telegram_notification_outbox') is null")" = t
echo 'PASS final-candidate rollback'
