#!/usr/bin/env bash
# MENGHAPUS SEMUA DATA lalu mengisi ulang proyek Supabase Cloud tertaut:
#   hapus auth.users → drop & buat ulang skema public → terapkan semua
#   migrasi → jalankan seed → verifikasi jumlah baris.
# Tidak menjalankan `config push` (config.toml untuk dev lokal, bukan produksi).
#
# Pakai:  scripts/reseed_remote.sh [--seed supabase/seed.sql] [--yes]
# Butuh:  CLI `supabase` dan .env.mcp berisi SUPABASE_ACCESS_TOKEN.
set -euo pipefail
cd "$(dirname "$0")/.."

SEED="seed.sql"   # relatif ke folder supabase/
ASSUME_YES=0
while [ $# -gt 0 ]; do
  case "$1" in
    --seed) SEED="${2#supabase/}"; shift 2 ;;
    --yes) ASSUME_YES=1; shift ;;
    *) echo "Argumen tidak dikenal: $1" >&2; exit 2 ;;
  esac
done

command -v supabase >/dev/null || { echo "CLI supabase tidak ditemukan." >&2; exit 1; }
[ -f .env.mcp ] || { echo ".env.mcp tidak ada (butuh SUPABASE_ACCESS_TOKEN)." >&2; exit 1; }
[ -f "supabase/$SEED" ] || { echo "Seed supabase/$SEED tidak ada." >&2; exit 1; }
set -a; . ./.env.mcp; set +a
: "${SUPABASE_ACCESS_TOKEN:?SUPABASE_ACCESS_TOKEN kosong di .env.mcp}"

REF="${SUPABASE_PROJECT_REF:-hsylxgnykwptporshkoc}"
q() { supabase db query --remote="$REF" --yes "$@"; }

echo "Target: proyek $REF"
supabase link --project-ref "$REF" >/dev/null
echo "Isi saat ini:"
q "select (select count(*) from auth.users) as users,
          (select count(*) from public.bookings) as bookings,
          (select count(*) from public.payments) as payments;" || true

if [ "$ASSUME_YES" -ne 1 ]; then
  echo
  echo "Ini MENGHAPUS PERMANEN semua pengguna, data, dan riwayat migrasi di $REF."
  read -r -p "Ketik ref proyek untuk melanjutkan: " ANS
  [ "$ANS" = "$REF" ] || { echo "Dibatalkan."; exit 1; }
fi

echo "== 1/4 hapus auth.users"
q "drop schema if exists private cascade; truncate table auth.users cascade;"

echo "== 2/4 kosongkan skema public + riwayat migrasi"
q "drop schema if exists public cascade;
   create schema public;
   grant usage on schema public to postgres, anon, authenticated, service_role;
   alter default privileges in schema public grant all on tables to postgres, anon, authenticated, service_role;
   alter default privileges in schema public grant all on functions to postgres, anon, authenticated, service_role;
   alter default privileges in schema public grant all on sequences to postgres, anon, authenticated, service_role;
   delete from supabase_migrations.schema_migrations;"

echo "== 3/4 reset + migrasi + seed ($SEED)"
SUPABASE_YES=1 supabase db reset --remote="$REF" --sql-paths "$SEED" --yes

echo "== 4/4 verifikasi"
q "select 'auth.users' as tabel, count(*) from auth.users
   union all select 'profiles', count(*) from public.profiles
   union all select 'venues', count(*) from public.venues
   union all select 'bookings', count(*) from public.bookings
   union all select 'payments', count(*) from public.payments
   union all select 'buckets', count(*) from storage.buckets
   union all select 'cron jobs', count(*) from cron.job
   union all select 'migrasi', count(*) from supabase_migrations.schema_migrations;"
echo "Selesai."
