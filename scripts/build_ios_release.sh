#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f "supabase.json" ]]; then
  echo "Error: supabase.json not found in $ROOT_DIR" >&2
  echo "Create supabase.json with SUPABASE_URL, SUPABASE_ANON_KEY, and SUMUP_AFFILIATE_KEY before building for release." >&2
  exit 1
fi

flutter pub get
flutter build ipa --release \
  --dart-define-from-file=supabase.json \
  --export-options-plist=ios/ExportOptions.plist

echo ""
echo "Archive ready at: $ROOT_DIR/build/ios/ipa/"
echo "Upload via Xcode Organizer (Window -> Organizer) or Apple Transporter."
