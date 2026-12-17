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
flutter build ios --release --no-codesign --dart-define-from-file=supabase.json

rm -rf build/ios/archive build/ios/ipa

xcodebuild \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath build/ios/archive/Runner.xcarchive \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  archive

xcodebuild \
  -exportArchive \
  -archivePath build/ios/archive/Runner.xcarchive \
  -exportOptionsPlist ios/ExportOptions.plist \
  -exportPath build/ios/ipa \
  -allowProvisioningUpdates

echo ""
echo "Signed App Store IPA ready at: $ROOT_DIR/build/ios/ipa/"
echo "Upload via Apple Transporter or Xcode Organizer."
