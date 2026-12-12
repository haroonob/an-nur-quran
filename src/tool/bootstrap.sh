#!/usr/bin/env bash
# Bootstrap the Flutter native projects (android/ios/...) WITHOUT clobbering
# the hand-written lib/ and pubspec.yaml, then inject the platform permissions
# the app needs (internet, microphone, notifications) and fetch packages.
#
# Safe to run more than once.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$(pwd)"
echo "==> Project root: $ROOT"

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: flutter is not on PATH. Install it first (see README)." >&2
  exit 1
fi

# 1. Preserve our source before 'flutter create' can overwrite it.
TMP="$(mktemp -d)"
echo "==> Backing up lib/ and pubspec.yaml to $TMP"
cp -R lib "$TMP/lib"
cp pubspec.yaml "$TMP/pubspec.yaml"
[ -f analysis_options.yaml ] && cp analysis_options.yaml "$TMP/analysis_options.yaml"

# 2. Generate native scaffolding (android, ios, etc.) in place.
echo "==> Running flutter create"
flutter create --org com.hifzapp --project-name hifzapp \
  --platforms=android,ios .

# 3. Restore our source (flutter create rewrites lib/main.dart & pubspec).
echo "==> Restoring source"
rm -rf lib
cp -R "$TMP/lib" lib
cp "$TMP/pubspec.yaml" pubspec.yaml
[ -f "$TMP/analysis_options.yaml" ] && cp "$TMP/analysis_options.yaml" analysis_options.yaml
rm -rf "$TMP"

# 4. Inject Android permissions into the generated manifest.
python3 tool/patch_android.py

# 5. Inject iOS usage descriptions.
python3 tool/patch_ios.py || echo "   (iOS patch skipped — not on macOS or Runner missing)"

# 6. Fetch packages.
echo "==> flutter pub get"
flutter pub get

echo ""
echo "==> Done. Next:"
echo "   Run on a device:        flutter run"
echo "   Build Android APK:      flutter build apk --release"
echo "   Build Android bundle:   flutter build appbundle --release"
echo "   Build iOS (macOS only): flutter build ios --release"
