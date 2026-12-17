#!/usr/bin/env bash
# Assemble a REVIEW candidate; never automatically connect to a database.
set -euo pipefail
d="$(cd "$(dirname "$0")/../docs/fmv2-drafts" && pwd)"
{
 echo 'BEGIN;'
 echo "SET LOCAL lock_timeout='5s';"
 echo "SET LOCAL statement_timeout='90s';"
 echo "SET LOCAL fmv2.release_reviewed='yes';"
 echo 'LOCK TABLE public.payments,public.expenses,public.cash_box_transfers,public.cash_boxes,public.telegram_notification_outbox,public.platform_audit_events,public.students,public.courses,public.enrollments,public.admins IN ACCESS EXCLUSIVE MODE;'
 cat "$d/P05_reviewed_demo_scope.sql"
 echo 'CREATE TEMP TABLE fmv2_preseed_outbox ON COMMIT DROP AS SELECT event_id FROM public.telegram_notification_outbox;'
 echo 'CREATE TEMP TABLE fmv2_before_counts ON COMMIT DROP AS SELECT (SELECT count(*) FROM public.students) students,(SELECT count(*) FROM public.courses) courses,(SELECT count(*) FROM public.enrollments) enrollments,(SELECT count(*) FROM public.admins) admins,(SELECT count(*) FROM auth.users) users;'
 cat "$d/P03_staging_additive_install.sql"
 cat "$d/P04_release_cleanup_candidate.sql"
 cat "$d/P02_seed_and_assertions.sql"
 cat "$d/P04_release_notification_candidate.sql"
 sed -e '/^BEGIN;$/d' -e '/^ROLLBACK;$/d' "$d/P02_cutover_prototype.sql"
 cat <<'SQL'
DO $post$
BEGIN
 IF EXISTS(SELECT 1 FROM public.payments) OR EXISTS(SELECT 1 FROM public.expenses) OR EXISTS(SELECT 1 FROM public.cash_box_transfers)
 OR (SELECT count(*) FROM public.cash_boxes WHERE is_active)<>2
 OR (SELECT count(*) FROM public.payment_methods WHERE is_active)<>5
 OR (SELECT count(*) FROM public.cash_boxes WHERE NOT is_active)<>3
 OR EXISTS(SELECT 1 FROM pg_temp.fmv2_before_counts b WHERE b.students<>(SELECT count(*) FROM public.students) OR b.courses<>(SELECT count(*) FROM public.courses) OR b.enrollments<>(SELECT count(*) FROM public.enrollments) OR b.admins<>(SELECT count(*) FROM public.admins) OR b.users<>(SELECT count(*) FROM auth.users))
 OR EXISTS(SELECT 1 FROM pg_temp.fmv2_preseed_outbox o WHERE NOT EXISTS(SELECT 1 FROM public.telegram_notification_outbox n WHERE n.event_id=o.event_id))
 THEN RAISE EXCEPTION 'Release postflight failed'; END IF;
 RAISE NOTICE 'FMV2 release candidate postflight passed';
END;
$post$;
-- Mandatory rollback in review artifact; do not replace until release approval.
ROLLBACK;
SQL
}
