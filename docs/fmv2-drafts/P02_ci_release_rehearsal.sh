#!/usr/bin/env bash
# Build an isolated RELEASE REHEARSAL candidate, never a hosted migration.
set -euo pipefail
test "${PGDATABASE:-}" = fmv2_ci
test "${PGHOST:-}" = 127.0.0.1
test "$(psql -X -Atc "select current_database() || ':' || (to_regprocedure('private.fixture_box_guard()') is not null)::text")" = fmv2_ci:true
d=docs/fmv2-drafts
out=/tmp/fmv2-release-rehearsal.sql
{
  sed '/^ROLLBACK;$/d' "$d/P02_schema_prototype.sql"
  cat "$d/P02_management_prototype.sql"
  cat "$d/P02_ci_cleanup_rehearsal.sql"
  cat "$d/P02_seed_and_assertions.sql"
  cat "$d/P02_protection_prototype.sql"
  sed -e '/^BEGIN;$/d' -e '/^ROLLBACK;$/d' "$d/P02_cutover_prototype.sql"
  cat "$d/P02_removal_prototype.sql"
  cat "$d/P02_recovery_prototype.sql"
  echo 'COMMIT;'
} > "$out"
# This COMMIT is restricted to disposable local synthetic Postgres.
psql -X -v ON_ERROR_STOP=1 -f "$out"
psql -X -v ON_ERROR_STOP=1 -f "$d/P02_release_postflight.sql"
