#!/usr/bin/env bash
# Owner-authorized export only. Never print database URL, dumps, passphrase or raw CLI errors.
set +x
set -euo pipefail
umask 077
mode="${1:?mode required}"
case "$mode" in fixture|production) ;; *) exit 2;; esac
: "${FMV2_DB_URL:?missing database connection secret}"
: "${FMV2_BACKUP_PASSPHRASE:?missing encryption secret}"
if (( ${#FMV2_BACKUP_PASSPHRASE} < 32 )) || [[ "$FMV2_BACKUP_PASSPHRASE" == *$'\n'* ]]; then
  echo 'Encryption secret must be at least 32 characters, single line.'; exit 2
fi
# Strict target allowlist; URL is never emitted to workflow logs.
url="$(python3 - "$mode" <<'PY'
import os,sys,urllib.parse as u
p=u.urlsplit(os.environ['FMV2_DB_URL'])
host=p.hostname or ''
user=u.unquote(p.username or '')
if p.scheme not in ('postgresql','postgres') or p.port!=5432 or p.path!='/postgres' or not p.password or p.fragment:
    raise SystemExit('Unexpected connection format')
if sys.argv[1]=='production':
    ref='urmkcixqpoqkiosihhal'
    direct=host==f'db.{ref}.supabase.co' and user=='postgres'
    pool=host.endswith('.pooler.supabase.com') and user==f'postgres.{ref}'
    if not (direct or pool): raise SystemExit('Wrong database target; use TrainerPro session pooler')
    q=dict(u.parse_qsl(p.query))
    if set(q)-{'sslmode'} or q.get('sslmode','require') not in ('require','verify-full'):
        raise SystemExit('Unexpected TLS options')
    p=p._replace(query=u.urlencode({'sslmode':q.get('sslmode','require')}))
else:
    if host!='127.0.0.1' or user!='postgres': raise SystemExit('Wrong test target')
print(u.urlunsplit(p))
PY
)"
work="$(mktemp -d "$RUNNER_TEMP/fmv2-backup.XXXXXXXX")"
out="$RUNNER_TEMP/fmv2-encrypted"
mkdir -m 700 -p "$out"
trap 'rm -rf -- "$work"' EXIT
export GNUPGHOME="$work/gnupg"
mkdir -m 700 "$GNUPGHOME"
# Avoid raw CLI output even on failure; some errors can include sensitive values.
dump() {
  local label="$1"; shift
  if ! supabase db dump --db-url "$url" -f "$work/$label.sql" "$@" >"$work/cli.log" 2>&1; then
    echo "Export failed: $label. No backup published; check connection/settings privately."
    exit 1
  fi
  test -s "$work/$label.sql" || { echo "Empty export: $label"; exit 1; }
  echo "Exported $label"
}
dump roles --role-only
dump schema
dump data --use-copy --data-only
# The dumps are three snapshots: ensure no concurrent writes during a release backup.
# Basic completeness check, not a full hosted restore test.
grep -qi 'cash_boxes' "$work/schema.sql"
grep -qi 'payments' "$work/data.sql"
(cd "$work" && sha256sum roles.sql schema.sql data.sql > SHA256SUMS)
tar -C "$work" -cf "$work/backup.tar" roles.sql schema.sql data.sql SHA256SUMS
artifact="$out/trainerpro-$mode.tar.gpg"
gpg --batch --yes --no-symkey-cache --pinentry-mode loopback --passphrase-fd 3 \
 --symmetric --cipher-algo AES256 --s2k-digest-algo SHA512 --s2k-count 65011712 \
 --output "$artifact" "$work/backup.tar" 3<<<"$FMV2_BACKUP_PASSPHRASE" >"$work/gpg.log" 2>&1
# Reopen encrypted output and compare bytes before any upload.
gpg --batch --yes --no-symkey-cache --pinentry-mode loopback --passphrase-fd 3 \
 --decrypt "$artifact" 3<<<"$FMV2_BACKUP_PASSPHRASE" 2>"$work/gpg.log" | cmp -s "$work/backup.tar" -
(cd "$out" && sha256sum "$(basename "$artifact")" > "$(basename "$artifact").sha256")
if [[ "$mode" == fixture ]]; then
  # Restore synthetic schema and data in a separate database. Never production.
  createdb -h 127.0.0.1 -U postgres fmv2_restore
  if ! psql -X -h 127.0.0.1 -U postgres -d fmv2_restore -v ON_ERROR_STOP=1 --single-transaction \
    -f "$work/schema.sql" -f "$work/data.sql" >"$work/restore.log" 2>&1; then
    echo 'Fixture restore failed'; exit 1
  fi
  test "$(psql -X -h 127.0.0.1 -U postgres -d fmv2_restore -Atc 'SELECT count(*) FROM public.payments')" = 2
  echo 'PASS synthetic restore 2/2 rows'
fi
echo 'PASS encrypted archive round-trip and checksums'
echo 'Plaintext removed from temporary workspace at exit.'
