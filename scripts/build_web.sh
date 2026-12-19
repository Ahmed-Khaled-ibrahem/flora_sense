#!/usr/bin/env bash
# Builds the FloraSense dashboard and packs it for Hostinger.
# Usage:  ./scripts/build_web.sh
# Output: build/florasense_web.zip  -> upload to public_html and extract
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo "Missing .env  ->  cp .env.example .env  and fill in the MQTT values" >&2
  exit 1
fi

echo "==> Building Flutter web (release)"
flutter build web --release --dart-define-from-file=.env "$@"

# Make sure the server rules are in the build (dotfiles can be skipped)
cp web/.htaccess build/web/.htaccess

echo "==> Zipping build/web"
rm -f build/florasense_web.zip
(cd build/web && zip -qr ../florasense_web.zip . -x '.DS_Store' '*.map' '*.symbols')

echo ""
echo "Done: build/florasense_web.zip ($(du -h build/florasense_web.zip | cut -f1))"
echo "Upload it to Hostinger public_html and extract it there."
