#!/usr/bin/env bash
# Actual independent sessions, synthetic database only.
set -euo pipefail
test "${PGDATABASE:-}" = fmv2_ci
test "${PGHOST:-}" = 127.0.0.1
test "$(psql -X -Atc "select current_database() || ':' || (to_regprocedure('private.fixture_box_guard()') is not null)::text")" = fmv2_ci:true
actor=00000000-0000-0000-0000-000000000001
enr=20000000-0000-0000-0000-000000000001
method="$(psql -X -Atc "select payment_method_id from public.payment_methods where name='إنستاباي المصري'")"
req=41000000-0000-0000-0000-000000000001
# Two independent connections race on the same request ID.
for i in 1 2; do
  psql -X -v ON_ERROR_STOP=1 -At > "/tmp/fmv2-race-$i.log" <<SQL &
select set_config('request.jwt.claim.sub','$actor',false);
set role authenticated;
select payment_id from public.rbac_record_payment_v3('$enr','$method',25,'$req');
SQL
  if [ "$i" = 1 ]; then p1=$!; else p2=$!; fi
done
wait "$p1"; wait "$p2"
test "$(tail -1 /tmp/fmv2-race-1.log)" = "$(tail -1 /tmp/fmv2-race-2.log)"
test "$(psql -X -Atc "select count(*) from public.payments where request_id='$req'")" = 1
echo 'PASS concurrent duplicate submission'
# Seal wins first: hold shared lock until commit while another session attempts write.
req=41000000-0000-0000-0000-000000000002
psql -X -v ON_ERROR_STOP=1 -At > /tmp/fmv2-seal.log <<SQL &
begin;
select set_config('request.jwt.claim.sub','$actor',true);
set local role authenticated;
select public.rbac_fmv2_reconcile_payment('$req');
select pg_sleep(2);
commit;
SQL
seal_pid=$!
# Poll actual advisory lock instead of guessing whether sealing started.
for i in $(seq 1 40); do
  if test "$(psql -X -Atc "select count(*) from pg_locks where locktype='advisory' and granted")" != 0; then break; fi
  sleep .1
done
if psql -X -v ON_ERROR_STOP=1 -At >/tmp/fmv2-late.log 2>&1 <<SQL
select set_config('request.jwt.claim.sub','$actor',false);
set role authenticated;
select payment_id from public.rbac_record_payment_v3('$enr','$method',25,'$req');
SQL
then echo 'FAIL sealed request executed'; exit 1; fi
wait "$seal_pid"
grep -q 'Payment request sealed' /tmp/fmv2-late.log
test "$(psql -X -Atc "select count(*) from public.payments where request_id='$req'")" = 0
echo 'PASS seal versus late submission'
# Payment wins first: reconciliation must wait for commit and return recorded.
req=41000000-0000-0000-0000-000000000003
psql -X -v ON_ERROR_STOP=1 -At >/tmp/fmv2-first.log <<SQL &
begin;
select set_config('request.jwt.claim.sub','$actor',true);
set local role authenticated;
select payment_id from public.rbac_record_payment_v3('$enr','$method',25,'$req');
select pg_sleep(2);
commit;
SQL
writer_pid=$!
for i in $(seq 1 40); do
  if test "$(psql -X -Atc "select count(*) from pg_locks where locktype='advisory' and granted")" != 0; then break; fi
  sleep .1
done
psql -X -v ON_ERROR_STOP=1 -At >/tmp/fmv2-reconcile.log <<SQL
select set_config('request.jwt.claim.sub','$actor',false);
set role authenticated;
select public.rbac_fmv2_reconcile_payment('$req');
SQL
wait "$writer_pid"
test "$(tail -1 /tmp/fmv2-reconcile.log)" = recorded
test "$(psql -X -Atc "select count(*) from public.payments where request_id='$req'")" = 1
echo 'PASS committed payment versus reconciliation'
echo 'FMV2 CONCURRENCY PASS 3/3'
