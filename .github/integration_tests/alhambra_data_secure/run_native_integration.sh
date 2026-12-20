#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "Usage: $0 <device-id>" >&2
  exit 2
fi

DEVICE_ID="$1"
REPO_ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
SECURE_PACKAGE_PATH="$REPO_ROOT/packages/alhambra_data_secure"
NUMOU_PACKAGE_PATH="$REPO_ROOT/packages/alhambra_numou"
TEST_SOURCE="$REPO_ROOT/.github/integration_tests/alhambra_data_secure/secure_tenant_envelope_native_test.dart"
HOST_PARENT="$(mktemp -d "${RUNNER_TEMP:-/tmp}/alhambra-secure-storage-host.XXXXXX")"
HOST_DIR="$HOST_PARENT/host"
trap 'rm -rf "$HOST_PARENT"' EXIT

flutter create --platforms=android,ios --project-name alhambra_secure_storage_native_host "$HOST_DIR"

cat > "$HOST_DIR/pubspec.yaml" <<EOF
name: alhambra_secure_storage_native_host
description: Temporary native host for Alhambra secure tenant envelope integration tests.
publish_to: none

environment:
  sdk: ">=3.0.0 <4.0.0"

dependencies:
  flutter:
    sdk: flutter
  alhambra_data_secure:
    path: "$SECURE_PACKAGE_PATH"
  alhambra_numou:
    path: "$NUMOU_PACKAGE_PATH"

dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter

dependency_overrides:
  flutter_secure_storage: 9.2.4

flutter:
  uses-material-design: true
EOF

mkdir -p "$HOST_DIR/integration_test"
cp "$TEST_SOURCE" "$HOST_DIR/integration_test/"
cd "$HOST_DIR"
flutter pub get
flutter pub deps --style=compact

# Phase one writes the envelope through the real platform Keychain/Keystore.
flutter test integration_test/secure_tenant_envelope_native_test.dart \
  --dart-define=M9_PHASE=write --reporter expanded -d "$DEVICE_ID"

# Terminate the host process externally. The verify phase relaunches the same
# application identity and must read the previously stored native envelope.
if [[ "$(uname -s)" == "Darwin" ]]; then
  PROJECT_FILE="$HOST_DIR/ios/Runner.xcodeproj"
  APP_ID="$(xcodebuild -showBuildSettings -project "$PROJECT_FILE" -scheme Runner -configuration Debug -sdk iphonesimulator | sed -n 's/^[[:space:]]*PRODUCT_BUNDLE_IDENTIFIER = //p' | head -n 1 | tr -d '[:space:]')"
  if [[ -z "$APP_ID" ]]; then
    echo "Could not determine generated iOS bundle identifier." >&2
    exit 1
  fi
  # A failed terminate must fail the harness. Silently ignoring it would allow
  # the verify phase to pass without proving that the host process was stopped.
  if ! xcrun simctl terminate "$DEVICE_ID" "$APP_ID"; then
    echo "Could not terminate iOS host application; process-restart evidence is invalid." >&2
    exit 1
  fi
else
  GRADLE_FILE="$HOST_DIR/android/app/build.gradle"
  if [[ ! -f "$GRADLE_FILE" ]]; then
    GRADLE_FILE="$HOST_DIR/android/app/build.gradle.kts"
  fi
  APP_ID="$(grep -Eho 'applicationId[[:space:]]*=?[[:space:]]*"[^"]+"' "$GRADLE_FILE" | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')"
  if [[ -z "$APP_ID" ]]; then
    echo "Could not determine generated Android application ID." >&2
    exit 1
  fi
  adb -s "$DEVICE_ID" shell am force-stop "$APP_ID"
  if adb -s "$DEVICE_ID" shell pidof "$APP_ID" >/dev/null 2>&1; then
    echo "Android application process remained alive after force-stop." >&2
    exit 1
  fi
fi

# Phase two verifies persistence after a fresh process and removes test data.
flutter test integration_test/secure_tenant_envelope_native_test.dart \
  --dart-define=M9_PHASE=verify --reporter expanded -d "$DEVICE_ID"
