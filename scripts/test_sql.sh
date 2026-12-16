#!/usr/bin/env bash
# Menguji migrasi + seed + pgTAP di Postgres sekali pakai (Docker).
# Image default: rapatin-pg17-pgtap (postgres:17 + pgtap). Ganti dengan PG_IMAGE.
# Tidak menyentuh Supabase cloud. Container dihapus di akhir.
set -euo pipefail
cd "$(dirname "$0")/.."
IMAGE="${PG_IMAGE:-rapatin-pg17-pgtap:latest}"
NAME="rapatin-sql-test-$$"
cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker run -d --name "$NAME" -e POSTGRES_PASSWORD=pw -v "$PWD/supabase:/supabase:ro" "$IMAGE" >/dev/null
for _ in $(seq 1 40); do
  docker exec "$NAME" pg_isready -U postgres >/dev/null 2>&1 && break
  sleep 1
done
sleep 2
psql() { docker exec -i "$NAME" psql -U postgres -v ON_ERROR_STOP=1 -q "$@"; }

echo "== stubs Supabase"
psql -f /supabase/local/support/00_supabase_stubs.sql
for f in supabase/migrations/*.sql; do
  echo "== migrasi $(basename "$f")"
  psql -f "/supabase/migrations/$(basename "$f")"
done
if [ -f supabase/seed.sql ]; then
  echo "== seed.sql"
  # UUID tetap: tes pgTAP memakai tests.id(); produksi/lokal biasa memakai UUID acak.
  docker exec -i -e PGOPTIONS='-c seed.random_ids=off' "$NAME" psql -U postgres -v ON_ERROR_STOP=1 -q -f /supabase/seed.sql
fi
echo "== pgTAP"
psql -c "create extension if not exists pgtap;"
fail=0
for t in supabase/tests/database/*.sql; do
  [ -e "$t" ] || continue
  echo "-- $(basename "$t")"
  out=$(cat supabase/tests/support/helpers.sql "$t" | docker exec -i "$NAME" psql -U postgres -q -t -A 2>&1) || true
  echo "$out"
  if echo "$out" | grep -qE '^not ok|ERROR|Looks like you failed'; then fail=1; fi
done
exit $fail
