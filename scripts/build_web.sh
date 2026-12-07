#!/usr/bin/env bash
# Build web: aplikasi penyewa/mitra (build/web_app) dan admin (build/web_admin).
# Dua proyek Cloudflare Pages terpisah; admin diberi noindex.
set -euo pipefail
cd "$(dirname "$0")/.."
DEFINES=()
[ -f .env.json ] && DEFINES+=(--dart-define-from-file=.env.json)

flutter build web --release -t lib/main.dart -o build/web_app "${DEFINES[@]}"
flutter build web --release -t lib/main_admin.dart -o build/web_admin "${DEFINES[@]}"

cat > build/web_admin/_headers <<'H'
/*
  X-Robots-Tag: noindex, nofollow
H
printf 'User-agent: *\nDisallow: /\n' > build/web_admin/robots.txt
echo "OK: build/web_app, build/web_admin"
