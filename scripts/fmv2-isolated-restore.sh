#!/usr/bin/env bash
# Never connect to hosted DB. No external services, secrets in SQL logs or plaintext artifacts.
set +x
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
umask 077
: "${FMV2_BACKUP_PASSPHRASE:?missing encryption secret}"
w="$(mktemp -d "$RUNNER_TEMP/fmv2-restore.XXXXXXXX")"
input="$RUNNER_TEMP/fmv2-restore-input"
export GNUPGHOME="$w/gnupg"
mkdir -m 700 "$GNUPGHOME"
cleanup() {
  (cd "$w/local" && supabase stop --no-backup >/dev/null 2>&1) || true
  rm -rf -- "$w" "$input"
}
trap cleanup EXIT
(cd "$input" && sha256sum -c trainerpro-production.tar.gpg.sha256 >/dev/null)
gpg --batch --yes --no-symkey-cache --pinentry-mode loopback --passphrase-fd 3 --decrypt "$input/trainerpro-production.tar.gpg" 3<<<"$FMV2_BACKUP_PASSPHRASE" >"$w/backup.tar" 2>"$w/gpg.log"
test "$(tar -tf "$w/backup.tar" | LC_ALL=C sort | tr '\n' ' ')" = 'SHA256SUMS data.sql roles.sql schema.sql '
tar -xf "$w/backup.tar" -C "$w" --no-same-owner --no-same-permissions
(cd "$w" && sha256sum -c SHA256SUMS >/dev/null)
echo 'PASS actual archive decryption and checksums'
mkdir "$w/local"
cd "$w/local"
supabase init >"$w/start.log" 2>&1
if ! supabase db start >>"$w/start.log" 2>&1; then
  echo 'Local Supabase database startup failed; no restore attempted.'; exit 1
fi
# CLI-created local database ONLY. Disable external network access before import.
db_container="$(docker ps --filter 'name=^/supabase_db_' --format '{{.ID}}')"
test "$(printf '%s\n' "$db_container" | wc -l)" = 1
test -n "$db_container"
# Disable pg_net, cron workers if present by using an isolated network and no external services.
# Docker exec via Unix socket remains available after disconnect.
for net in $(docker inspect --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$db_container"); do
  docker network disconnect "$net" "$db_container"
done
test "$(docker inspect --format '{{len .NetworkSettings.Networks}}' "$db_container")" = 0
echo 'PASS local database network isolation'
# Supabase's local postgres role may not be superuser. Restore via local bootstrap administrator only.
# No role definitions are skipped, weakened or changed in the source archive.
local_psql=(docker exec -i -u postgres "$db_container" psql -X -U supabase_admin -d postgres)
if [[ "$("${local_psql[@]}" -Atc 'SELECT rolsuper FROM pg_roles WHERE rolname=current_user' 2>"$w/local-auth.log")" != t ]]; then
  echo 'Local bootstrap administrator unavailable or not superuser; stop without import.'; exit 1
fi
echo 'PASS disposable bootstrap administrator verified'
# Align managed schemas before import. Local-only; no changes to existing column definitions.
if ! "${local_psql[@]}" -v ON_ERROR_STOP=1 -v VERBOSITY=verbose <"$repo_root/docs/fmv2-drafts/P05_local_managed_schema_compat.sql" >"$w/compat.log" 2>&1; then
  echo 'Managed schema compatibility failed.'
  grep -oE 'ERROR:  [0-9A-Z]{5}:' "$w/compat.log" | sort -u || true
  exit 1
fi
echo 'PASS managed schema additive compatibility'
# Copy files only into local container; no SQL text or raw error messages printed.
for f in roles.sql schema.sql data.sql; do
  docker cp "$w/$f" "$db_container:/tmp/fmv2-$f"
  docker exec -u root "$db_container" chown postgres:postgres "/tmp/fmv2-$f"
  docker exec -u root "$db_container" chmod 600 "/tmp/fmv2-$f"
  docker exec -u postgres "$db_container" test -r "/tmp/fmv2-$f"
done
if ! "${local_psql[@]}" --single-transaction -v ON_ERROR_STOP=1 -v VERBOSITY=verbose -f /tmp/fmv2-roles.sql -f /tmp/fmv2-schema.sql -c 'SET session_replication_role=replica' -f /tmp/fmv2-data.sql >"$w/restore.log" 2>&1; then
  # Report only SQLSTATE, if present, never raw data, SQL, identifiers or credentials.
  echo 'Actual archive restore failed; no production changes.'
  python3 - "$w/restore.log" <<'PY'
import re,sys
s=open(sys.argv[1],errors='replace').read()
for m in re.finditer(r'(?:fmv2-(roles|schema|data)\.sql:(\d+):\s*)?ERROR:\s+([0-9A-Z]{5}):',s):
    print('Restore diagnostic:',m.group(1) or 'unknown-stage',m.group(2) or 'unknown-line','SQLSTATE',m.group(3))
for label,pattern in [('file permissions','Permission denied'),('local authentication','password authentication failed'),('missing file','No such file or directory'),('local connection','connection to server')]:
    if pattern in s: print('Restore diagnostic category:',label)
PY
  exit 1
fi
"${local_psql[@]}" -v ON_ERROR_STOP=1 -At <<'SQL' >"$w/check.log" 2>&1
DO $qa$
BEGIN
 IF (SELECT count(*) FROM public.payments)<>5 OR (SELECT count(*) FROM public.expenses)<>2
 OR (SELECT count(*) FROM public.cash_box_transfers)<>2 OR (SELECT count(*) FROM public.cash_boxes)<>3
 OR (SELECT count(*) FROM public.students)<>5 OR (SELECT count(*) FROM public.courses)<>2
 OR (SELECT count(*) FROM public.enrollments)<>5
 OR (SELECT count(*) FROM public.admins)<>3
 OR (SELECT count(*) FROM auth.users)<>3
 OR (SELECT count(*) FROM storage.buckets)<>2
 OR (SELECT count(*) FROM storage.objects)<>0
 OR (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r' AND c.relrowsecurity)<>17
 THEN RAISE EXCEPTION 'Restored baseline mismatch'; END IF;
 IF EXISTS(SELECT 1 FROM public.admins a LEFT JOIN auth.users u ON u.id=a.auth_user_id WHERE u.id IS NULL)
 THEN RAISE EXCEPTION 'Restored auth relationship mismatch'; END IF;
END;$qa$;
SQL
echo 'PASS actual archive restore and application baseline checks'
# Verify each original COPY section's row count without printing row contents.
python3 "$repo_root/scripts/fmv2-copy-count-check.py" "$w/data.sql" >"$w/copy-counts.sql"
if ! "${local_psql[@]}" -v ON_ERROR_STOP=1 -At <"$w/copy-counts.sql" >"$w/copy-counts.log" 2>&1; then
  echo 'Archive COPY row count verification failed'; exit 1
fi
grep -q '^FMV2_COPY_COUNTS_PASS
# Review-only release rehearsal on restored baseline; assembler ends in ROLLBACK.
bash "$repo_root/scripts/fmv2-assemble-release.sh" >"$w/candidate.sql"
if ! "${local_psql[@]}" -v ON_ERROR_STOP=1 -v VERBOSITY=verbose <"$w/candidate.sql" >"$w/candidate.log" 2>&1; then
  echo 'Restored-baseline release rehearsal failed.'
  python3 - "$w/candidate.log" <<'PY'
import re,sys
s=open(sys.argv[1],errors='replace').read()
for code in re.findall(r'ERROR:\s+([0-9A-Z]{5}):',s): print('Candidate diagnostic SQLSTATE',code)
PY
  exit 1
fi
grep -q 'FMV2 release candidate postflight passed' "$w/candidate.log"
test "$("${local_psql[@]}" -Atc "SELECT to_regclass('public.payment_methods') IS NULL AND (SELECT count(*) FROM public.payments)=5 AND (SELECT count(*) FROM public.cash_boxes)=3")" = t
echo 'PASS actual restored-baseline release candidate and rollback'
 "$w/copy-counts.log"
echo 'PASS all archive COPY row counts'
# Review-only release rehearsal on restored baseline; assembler ends in ROLLBACK.
bash "$repo_root/scripts/fmv2-assemble-release.sh" >"$w/candidate.sql"
if ! "${local_psql[@]}" -v ON_ERROR_STOP=1 -v VERBOSITY=verbose <"$w/candidate.sql" >"$w/candidate.log" 2>&1; then
  echo 'Restored-baseline release rehearsal failed.'
  python3 - "$w/candidate.log" <<'PY'
import re,sys
s=open(sys.argv[1],errors='replace').read()
for code in re.findall(r'ERROR:\s+([0-9A-Z]{5}):',s): print('Candidate diagnostic SQLSTATE',code)
PY
  exit 1
fi
grep -q 'FMV2 release candidate postflight passed' "$w/candidate.log"
test "$("${local_psql[@]}" -Atc "SELECT to_regclass('public.payment_methods') IS NULL AND (SELECT count(*) FROM public.payments)=5 AND (SELECT count(*) FROM public.cash_boxes)=3")" = t
echo 'PASS actual restored-baseline release candidate and rollback'
