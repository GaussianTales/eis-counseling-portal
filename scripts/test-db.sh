#!/usr/bin/env bash
# Checks the database rules (row-level security) against a throwaway Postgres database.
#
#   Against plain Postgres:   DATABASE_URL=postgres://...  ./scripts/test-db.sh --stub
#   Against local Supabase:   ./scripts/test-db.sh   (uses `supabase status` DB URL by default)
#
# --stub loads a tiny stand-in for Supabase's auth schema first. Use it only on an
# EMPTY database you can throw away; the migration is applied, the check runs
# inside a transaction that is rolled back.
set -euo pipefail
cd "$(dirname "$0")/.."

DB_URL="${DATABASE_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"
PSQL=(psql "$DB_URL" -v ON_ERROR_STOP=1 -q -o /dev/null)

if [[ "${1:-}" == "--stub" ]]; then
  "${PSQL[@]}" -f supabase/tests/_stub_supabase.sql
  for f in supabase/migrations/*.sql; do "${PSQL[@]}" -f "$f"; done
fi

"${PSQL[@]}" -f supabase/tests/rls_check.sql 2>&1 | sed 's/.*NOTICE:  //'
echo "All row-level security checks passed."
