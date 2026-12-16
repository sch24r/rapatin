#!/usr/bin/env bash
# MENGHAPUS SEMUA DATA lalu mengisi ulang proyek Supabase Cloud tertaut:
#   [cadangan] → kosongkan Storage → kosongkan auth/public/policy storage/riwayat migrasi
#   → terapkan semua migrasi → seed → [akun uji live] → [berkas contoh] → verifikasi.
# Tidak menjalankan `config push` (config.toml untuk dev lokal, bukan produksi).
#
# Pakai:  ADMIN_PW=... scripts/reseed_remote.sh [--mode minimal|demo] [--yes] [--backup] [--with-livetest]
#   --mode minimal   (bawaan, untuk produksi) hanya akun admin; tidak ada data contoh sama sekali.
#   --mode demo      data demo lengkap (supabase/seed.sql) + berkas bukti contoh di Storage;
#                    wajib env DEMO_PW (sandi 9 akun demo). Jangan untuk produksi sungguhan:
#                    QRIS contoh dan akun demo ikut terpasang.
#   --backup         simpan dump data ke $HOME/.cache/rapatin-tmp/ sebelum menghapus (gagal = berhenti)
#   --with-livetest  tambah akun/venue uji live (supabase/livetest_seed.sql); wajib env LIVETEST_PW
# Sandi lewat variabel lingkungan atau .env.reseed (di-ignore git; contoh: .env.reseed.example);
# tidak pernah ditulis ke berkas yang di-commit. UUID semua baris
# diacak saat seed berjalan (bukan UUID tetap dari kode).
# Butuh:  CLI `supabase` (>= 3.5) dan .env.mcp berisi SUPABASE_ACCESS_TOKEN.
#
# YANG HILANG: semua pengguna, data, berkas Storage, dan PERUBAHAN MANUAL di dashboard/aplikasi
# (sandi yang pernah diganti, ruang/kapasitas yang diedit, QRIS sungguhan, dll).
# Urutan wipe/migrasi/seed/verifikasi diuji lokal di Docker (lihat supabase/local/support/reseed_*.sql),
# bukan terhadap proyek cloud.
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="minimal"
ASSUME_YES=0
BACKUP=0
LIVETEST=0
while [ $# -gt 0 ]; do
  case "$1" in
    --mode) MODE="${2:-}"; shift 2 ;;
    --yes) ASSUME_YES=1; shift ;;
    --backup) BACKUP=1; shift ;;
    --with-livetest) LIVETEST=1; shift ;;
    *) echo "Argumen tidak dikenal: $1" >&2; exit 2 ;;
  esac
done
case "$MODE" in
  minimal) SEED="seed_minimal.sql" ;;
  demo) SEED="seed.sql" ;;
  *) echo "--mode harus minimal atau demo." >&2; exit 2 ;;
esac

# Sandi masuk ke SQL lewat set_config; tolak karakter yang merusak kutipan/sed.
cek_pw() { # nama nilai min
  case "$2" in
    *"'"*|*'\'*|*'&'*|*'/'*|*'$'*) echo "$1 tak boleh memuat ' \\ & / \$." >&2; exit 1 ;;
  esac
  [ "${#2}" -ge "$3" ] || { echo "$1 minimal $3 karakter." >&2; exit 1; }
}

command -v supabase >/dev/null || { echo "CLI supabase tidak ditemukan." >&2; exit 1; }
[ -f .env.mcp ] || { echo ".env.mcp tidak ada (butuh SUPABASE_ACCESS_TOKEN)." >&2; exit 1; }
[ -f "supabase/$SEED" ] || { echo "Seed supabase/$SEED tidak ada." >&2; exit 1; }
for f in supabase/local/support/reseed_wipe.sql supabase/local/support/reseed_verify.sql; do
  [ -f "$f" ] || { echo "$f tidak ada." >&2; exit 1; }
done
set -a; . ./.env.mcp; set +a
: "${SUPABASE_ACCESS_TOKEN:?SUPABASE_ACCESS_TOKEN kosong di .env.mcp}"

# Sandi opsional dari .env.reseed (contoh: .env.reseed.example). Dibaca baris demi baris,
# tidak di-source (tidak ada eksekusi kode); env shell yang sudah ada diutamakan.
if [ -f .env.reseed ]; then
  perm=$(stat -c %a .env.reseed)
  [ "${perm: -2}" = "00" ] || { echo ".env.reseed terlalu terbuka ($perm). Jalankan: chmod 600 .env.reseed" >&2; exit 1; }
  while IFS='=' read -r k v || [ -n "$k" ]; do
    case "$k" in ADMIN_PW|DEMO_PW|LIVETEST_PW|SUPABASE_PROJECT_REF) ;; *) continue ;; esac
    v="${v%$'\r'}"; v="${v#[\"\']}"; v="${v%[\"\']}"
    [ -n "$v" ] && [ -z "${!k:-}" ] && export "$k=$v"
  done < .env.reseed
fi
: "${ADMIN_PW:?butuh env ADMIN_PW (sandi akun admin@rapatin.id)}"
cek_pw ADMIN_PW "$ADMIN_PW" 12
if [ "$MODE" = demo ]; then
  : "${DEMO_PW:?--mode demo butuh env DEMO_PW (sandi akun demo)}"
  cek_pw DEMO_PW "$DEMO_PW" 8
else
  DEMO_PW=""
fi
if [ "$LIVETEST" -eq 1 ]; then
  : "${LIVETEST_PW:?--with-livetest butuh env LIVETEST_PW}"
  cek_pw LIVETEST_PW "$LIVETEST_PW" 8
  [ -f supabase/livetest_seed.sql ] || { echo "supabase/livetest_seed.sql tidak ada." >&2; exit 1; }
fi

REF="${SUPABASE_PROJECT_REF:-hsylxgnykwptporshkoc}"
q() { supabase db query --remote="$REF" --yes "$@"; }
BUCKETS="venue-assets avatars payment-proofs dispute-evidence payout-proofs"
WORK="$(mktemp -d)"; chmod 700 "$WORK"
trap 'rm -rf "$WORK"' EXIT

echo "Target: proyek $REF   mode: $MODE"
supabase link --project-ref "$REF" >/dev/null
echo "Isi saat ini:"
q "select (select count(*) from auth.users) as users,
          (select count(*) from public.bookings) as bookings,
          (select count(*) from public.payments) as payments,
          (select count(*) from public.disputes) as disputes,
          (select count(*) from storage.objects) as berkas_storage;" || true

if [ "$ASSUME_YES" -ne 1 ]; then
  echo
  echo "Ini MENGHAPUS PERMANEN semua pengguna, data, berkas Storage, dan riwayat migrasi di $REF."
  [ "$BACKUP" -eq 1 ] || echo "Tanpa --backup: tidak ada cadangan. Perubahan manual (sandi, ruang, QRIS) tidak bisa dipulihkan."
  read -r -p "Ketik ref proyek untuk melanjutkan: " ANS
  [ "$ANS" = "$REF" ] || { echo "Dibatalkan."; exit 1; }
fi

if [ "$BACKUP" -eq 1 ]; then
  echo "== 0/6 cadangan data"
  OUT="$HOME/.cache/rapatin-tmp/reseed-backup-$(date -u +%Y%m%dT%H%M%SZ).sql"
  mkdir -p "$(dirname "$OUT")"
  supabase db dump --remote="$REF" --data-only --use-copy -f "$OUT"
  [ -s "$OUT" ] || { echo "Cadangan kosong; berhenti sebelum menghapus." >&2; exit 1; }
  chmod 600 "$OUT"
  echo "Cadangan: $OUT (jangan di-commit; memuat data pengguna)"
fi

# Storage dulu: tabel storage dilindungi trigger (tak bisa DELETE lewat SQL), jadi dikosongkan
# lewat Storage API. Bila gagal, berhenti SEBELUM ada yang dihapus di database.
echo "== 1/6 kosongkan Storage"
for b in $BUCKETS; do
  supabase --experimental storage rm -r "ss:///$b" --remote="$REF" >/dev/null 2>&1 || true
done
LEFT=$(q --read-only "select count(*) as n from storage.objects" 2>/dev/null | grep -o '"n": *"\?[0-9]*' | grep -o '[0-9]*$' | head -1)
[ "${LEFT:-x}" = "0" ] || { echo "Storage belum kosong (sisa: ${LEFT:-?}). Berhenti; database belum disentuh." >&2; exit 1; }

echo "== 2/6 kosongkan auth, skema public, policy storage, riwayat migrasi"
q -f supabase/local/support/reseed_wipe.sql

# Seed dijalankan sebagai SATU berkas bersama set_config sandi (satu sesi), bukan lewat
# `db reset --sql-paths`, karena seed membaca sandi dari konfigurasi sesi.
echo "== 3/6 migrasi + seed ($MODE)"
SUPABASE_YES=1 supabase db reset --remote="$REF" --no-seed --yes
SEEDF="$WORK/seed.sql"
{
  echo "do \$cfg\$ begin"
  echo "  perform set_config('seed.admin_pw', '$ADMIN_PW', false);"
  echo "  perform set_config('seed.demo_pw', '$DEMO_PW', false);"
  echo "end \$cfg\$;"
  cat "supabase/$SEED"
} > "$SEEDF"
chmod 600 "$SEEDF"
q -f "$SEEDF"
rm -f "$SEEDF"

if [ "$LIVETEST" -eq 1 ]; then
  echo "== 4/6 akun & venue uji live"
  LTF="$WORK/livetest.sql"
  sed "s/__LIVETEST_PW__/$LIVETEST_PW/g" supabase/livetest_seed.sql > "$LTF"
  chmod 600 "$LTF"
  q -f "$LTF"
  rm -f "$LTF"
else
  echo "== 4/6 akun uji live dilewati (tambahkan --with-livetest + LIVETEST_PW bila perlu)"
fi

# Mode demo: baris pembayaran/sengketa menunjuk path Storage; tanpa berkasnya, gambar bukti
# di aplikasi rusak. Unggah gambar contoh untuk setiap path yang dirujuk (path dibaca dari DB,
# jadi ikut UUID acak).
if [ "$MODE" = demo ]; then
  echo "== 5/6 berkas bukti contoh di Storage"
  IMG="$WORK/contoh.jpg"
  if command -v magick >/dev/null; then
    magick -size 480x320 xc:'#e5e7eb' -gravity center -pointsize 28 -fill '#4b5563' -annotate 0 'CONTOH BUKTI (DATA DEMO)' "$IMG"
  else
    # JPEG 1x1 sah sebagai pengganti bila ImageMagick tak ada.
    base64 -d > "$IMG" <<'B64'
/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=
B64
  fi
  PATHS=$(q --read-only "select proof_path as p from public.payments where proof_path is not null
    union select unnest(evidence_paths) from public.disputes
    union select unnest(partner_evidence_paths) from public.disputes
    union select unnest(renter_evidence_paths) from public.disputes" | grep -o '"p": *"[^"]*"' | sed 's/^"p": *"//; s/"$//')
  N=0
  for p in $PATHS; do
    supabase --experimental storage cp "$IMG" "ss:///${p%%/*}/${p#*/}" --remote="$REF" >/dev/null
    N=$((N + 1))
  done
  echo "Berkas contoh terunggah: $N"
else
  echo "== 5/6 berkas contoh dilewati (mode minimal tidak punya rujukan ke Storage)"
fi

echo "== 6/6 verifikasi"
OUTV="$(q -f supabase/local/support/reseed_verify.sql)"
echo "$OUTV" | grep -E '"(pemeriksaan|ok)"' | paste - - | sed 's/[[:space:]]\+/ /g'
if echo "$OUTV" | grep -q '"ok": false'; then
  echo "ADA PEMERIKSAAN GAGAL (lihat di atas)." >&2
  exit 1
fi
q "select 'auth.users' as tabel, count(*) from auth.users
   union all select 'profiles', count(*) from public.profiles
   union all select 'venues', count(*) from public.venues
   union all select 'bookings', count(*) from public.bookings
   union all select 'payments', count(*) from public.payments
   union all select 'buckets', count(*) from storage.buckets
   union all select 'berkas storage', count(*) from storage.objects
   union all select 'cron jobs', count(*) from cron.job
   union all select 'migrasi', count(*) from supabase_migrations.schema_migrations;"
NMIG=$(ls supabase/migrations/*.sql | wc -l)
echo "Migrasi di repo: $NMIG (harus sama dengan 'migrasi' di atas)."

echo "Langkah manual sesudahnya:"
echo " - Semua sesi login lama tidak berlaku."
if [ "$MODE" = minimal ]; then
  echo " - Masuk sebagai admin@rapatin.id (sandi dari ADMIN_PW), lalu di Admin → Pengaturan pembayaran pasang QRIS dan isi rekening pencairan (belum ada di mode minimal)."
else
  echo " - Seed demo memuat QRIS contoh: ganti di Admin → Pengaturan pembayaran sebelum dipakai sungguhan."
fi
echo " - Dashboard → Auth: aktifkan 'Leaked password protection'. pg_cron harus aktif (jadwal dibuat migrasi 05)."
echo "Selesai."
