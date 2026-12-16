#!/usr/bin/env bash
# Build web: aplikasi penyewa/mitra (build/web_app) dan admin (build/web_admin).
# Dua proyek statis terpisah (Vercel / Cloudflare Pages); admin diberi noindex.
set -euo pipefail
cd "$(dirname "$0")/.."
# Konfigurasi harus eksplisit: `build_web.sh` memakai ENV_FILE / .env.json (Supabase);
# `build_web.sh demo` memakai env.demo.json (data contoh in-memory).
if [ "${1:-}" = "demo" ]; then
  ENV_FILE=env.demo.json
elif [ -n "${ENV_FILE:-}" ] && [ -f "$ENV_FILE" ]; then
  :
elif [ -f .env.json ]; then
  ENV_FILE=.env.json
else
  echo "Tidak ada .env.json. Salin .env.json.example, atau jalankan: $0 demo" >&2
  exit 1
fi
DEFINES=(--dart-define-from-file="$ENV_FILE")

flutter build web --release -t lib/main.dart -o build/web_app "${DEFINES[@]}"
flutter build web --release -t lib/main_admin.dart -o build/web_admin "${DEFINES[@]}"

# web/index.html bertema admin; web penyewa/mitra diberi judul netral dan boleh diindeks.
sed -i 's#<title>Rapatin Admin</title>#<title>Rapatin</title>#; s#content="Panel admin internal Rapatin."#content="Booking ruang rapat kafe untuk mahasiswa."#; s#content="Rapatin Admin"#content="Rapatin"#; /<meta name="robots" content="noindex">/d' build/web_app/index.html
sed -i 's#Panel admin internal Rapatin.#Booking ruang rapat kafe untuk mahasiswa.#; s#Rapatin Admin#Rapatin#g' build/web_app/manifest.json

# Vercel: rewrite SPA untuk web_app (path URL) & header noindex untuk web_admin.
cat > build/web_app/vercel.json <<'JSON'
{
  "framework": null,
  "rewrites": [
    { "source": "/(.*)", "destination": "/index.html" }
  ]
}
JSON

cat > build/web_admin/vercel.json <<'JSON'
{
  "framework": null,
  "headers": [
    {
      "source": "/(.*)",
      "headers": [
        { "key": "X-Robots-Tag", "value": "noindex, nofollow" }
      ]
    }
  ]
}
JSON

# Cloudflare Pages: _headers + robots.txt (diabaikan Vercel, tetap kompatibel).
cat > build/web_admin/_headers <<'H'
/*
  X-Robots-Tag: noindex, nofollow
H
printf 'User-agent: *\nDisallow: /\n' > build/web_admin/robots.txt
echo "OK: build/web_app, build/web_admin"
