#!/usr/bin/env bash
# Menguji alur reseed (supabase/local/support/reseed_wipe.sql + reseed_verify.sql dan seed
# bersandi/UUID acak) di Postgres sekali pakai (Docker), tanpa menyentuh Supabase cloud:
#   migrasi → seed demo (UUID acak) → verifikasi → seed_no_qris → wipe → migrasi ulang
#   → seed minimal → verifikasi → livetest_seed → penghitungan baris.
# Stub Supabase lokal tidak punya pg_cron/audit log; langkah itu dilewati wipe (lihat berkasnya).
# Image: rapatin-pg17-pgtap (ganti dengan PG_IMAGE).
set -euo pipefail
cd "$(dirname "$0")/.."
IMAGE="${PG_IMAGE:-rapatin-pg17-pgtap:latest}"
NAME="rapatin-reseed-test-$$"
cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker run -d --name "$NAME" -e POSTGRES_PASSWORD=pw -v "$PWD/supabase:/supabase:ro" "$IMAGE" >/dev/null
for _ in $(seq 1 40); do
  docker exec "$NAME" pg_isready -U postgres >/dev/null 2>&1 && break
  sleep 1
done
sleep 2
psql() { docker exec -i "$NAME" psql -U postgres -v ON_ERROR_STOP=1 -q "$@"; }
val() { psql -t -A -c "$1"; }

migrate() {
  for f in supabase/migrations/*.sql; do
    psql -f "/supabase/migrations/$(basename "$f")" >/dev/null
  done
}

# Semua pemeriksaan reseed_verify.sql harus ok = true.
verify() {
  local out
  out=$(psql -t -A -F '|' -f /supabase/local/support/reseed_verify.sql)
  echo "$out"
  if echo "$out" | grep -q '|f$'; then
    echo "GAGAL: ada pemeriksaan reseed_verify.sql yang tidak ok ($1)." >&2
    exit 1
  fi
}

# Hitungan baris harus persis sama dengan yang diharapkan.
expect() { # deskripsi sql harapan
  local got
  got=$(val "$2")
  if [ "$got" != "$3" ]; then
    echo "GAGAL: $1 — dapat '$got', harapan '$3'." >&2
    exit 1
  fi
  echo "ok: $1 = $got"
}

echo "== stubs + migrasi"
psql -f /supabase/local/support/00_supabase_stubs.sql >/dev/null
migrate

echo "== seed demo (UUID acak, sandi dari set_config)"
# Satu sesi: set_config lalu seed, seperti reseed_remote.sh.
{
  echo "do \$cfg\$ begin"
  echo "  perform set_config('seed.admin_pw', 'admin-pw-uji-123', false);"
  echo "  perform set_config('seed.demo_pw', 'demo-pw-uji', false);"
  echo "end \$cfg\$;"
  cat supabase/seed.sql
} | psql >/dev/null
verify demo
expect "booking demo" "select count(*) from public.bookings" 20
expect "sandi admin dari set_config" \
  "select (encrypted_password = extensions.crypt('admin-pw-uji-123', encrypted_password))::text from auth.users where email = 'admin@rapatin.id'" true
expect "sandi demo dari set_config" \
  "select (encrypted_password = extensions.crypt('demo-pw-uji', encrypted_password))::text from auth.users where email = 'mitra1@rapatin.id'" true

echo "== seed_no_qris"
psql -f /supabase/seed_no_qris.sql >/dev/null
expect "QRIS dikosongkan" "select (qris_emv is null)::text from public.payment_settings" true

echo "== wipe + migrasi ulang"
psql -f /supabase/local/support/reseed_wipe.sql >/dev/null
expect "auth.users kosong sesudah wipe" "select count(*) from auth.users" 0
migrate

echo "== seed minimal"
{
  echo "do \$cfg\$ begin"
  echo "  perform set_config('seed.admin_pw', 'admin-pw-uji-123', false);"
  echo "  perform set_config('seed.demo_pw', '', false);"
  echo "end \$cfg\$;"
  cat supabase/seed_minimal.sql
} | psql >/dev/null
verify minimal
expect "hanya satu akun (admin)" "select count(*) from auth.users" 1
expect "tak ada booking" "select count(*) from public.bookings" 0
expect "tak ada tempat" "select count(*) from public.venues" 0

echo "== livetest_seed"
sed 's/__LIVETEST_PW__/livetest-pw-uji/g' supabase/livetest_seed.sql | psql >/dev/null
expect "admin + 2 akun livetest" "select count(*) from auth.users" 3
expect "satu venue livetest" "select count(*) from public.venues where name = 'LIVE-TEST Venue'" 1
verify livetest

echo "Reseed OK."
