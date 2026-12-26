#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "Usage: $0 <device-id>" >&2
  exit 2
fi

DEVICE_ID="$1"
REPO_ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PACKAGE_PATH="$REPO_ROOT/packages/alhambra_data_sqflite"
HOST_PACKAGE_PATH="$REPO_ROOT/packages/alhambra_plugin_host"
DATA_PACKAGE_PATH="$REPO_ROOT/packages/alhambra_data"
TEST_DIR="$REPO_ROOT/.github/integration_tests/alhambra_data_sqflite"
HOST_PARENT="$(mktemp -d "${RUNNER_TEMP:-/tmp}/alhambra-sqflite-host.XXXXXX")"
HOST_DIR="$HOST_PARENT/host"
trap 'rm -rf "$HOST_PARENT"' EXIT

flutter create --platforms=android,ios --project-name alhambra_sqflite_host "$HOST_DIR"

python3 - "$HOST_DIR/pubspec.yaml" "$PACKAGE_PATH" "$HOST_PACKAGE_PATH" "$DATA_PACKAGE_PATH" <<'PY'
from pathlib import Path
import sys

manifest = Path(sys.argv[1])
package_path = Path(sys.argv[2]).as_posix()
host_package_path = Path(sys.argv[3]).as_posix()
data_package_path = Path(sys.argv[4]).as_posix()
content = manifest.read_text()
dependency_anchor = "dependencies:\n  flutter:\n    sdk: flutter"
dependency_replacement = (
    dependency_anchor
    + "\n  alhambra_data_sqflite:\n    path: "
    + package_path
    + "\n  alhambra_plugin_host:\n    path: "
    + host_package_path
    + "\n  alhambra_data:\n    path: "
    + data_package_path
)
dev_anchor = "dev_dependencies:\n  flutter_test:\n    sdk: flutter"
dev_replacement = (
    dev_anchor
    + "\n  integration_test:\n    sdk: flutter"
)
if dependency_anchor not in content or dev_anchor not in content:
    raise SystemExit("Generated Flutter pubspec layout was not recognized.")
content = content.replace(dependency_anchor, dependency_replacement, 1)
content = content.replace(dev_anchor, dev_replacement, 1)
manifest.write_text(content)
PY

mkdir -p "$HOST_DIR/integration_test"
cp "$TEST_DIR/sqflite_native_integration_test.dart" "$HOST_DIR/integration_test/"
cp "$TEST_DIR/sqflite_app_lifecycle_resume_test.dart" "$HOST_DIR/integration_test/"
cp "$TEST_DIR/sqflite_android_background_resume_test.dart" "$HOST_DIR/integration_test/"
cp "$TEST_DIR/dashboard_preference_native_integration_test.dart" "$HOST_DIR/integration_test/"
cp "$TEST_DIR/dashboard_preference_process_restart_test.dart" "$HOST_DIR/integration_test/"
cp "$TEST_DIR/dashboard_preference_interrupted_write_test.dart" "$HOST_DIR/integration_test/"
cd "$HOST_DIR"
flutter pub get

# Retain the M20 low-level and preference-store conformance checks.
flutter test integration_test/sqflite_native_integration_test.dart --reporter expanded -d "$DEVICE_ID"
flutter test integration_test/sqflite_app_lifecycle_resume_test.dart --reporter expanded -d "$DEVICE_ID"
flutter test integration_test/sqflite_android_background_resume_test.dart --reporter expanded -d "$DEVICE_ID"
flutter test integration_test/dashboard_preference_native_integration_test.dart --reporter expanded -d "$DEVICE_ID"
flutter test integration_test/dashboard_preference_interrupted_write_test.dart --reporter expanded -d "$DEVICE_ID"

# Phase one writes and commits data using the real native SQLite plugin.
flutter test integration_test/dashboard_preference_process_restart_test.dart \
  --dart-define=M21_PHASE=write --reporter expanded -d "$DEVICE_ID"

# Terminate the app process externally. The next Flutter test invocation
# relaunches the same application identity and must retain its app data.
if [[ "$(uname -s)" == "Darwin" ]]; then
  PROJECT_FILE="$HOST_DIR/ios/Runner.xcodeproj"
  APP_ID="$(xcodebuild -showBuildSettings -project "$PROJECT_FILE" -scheme Runner -configuration Debug -sdk iphonesimulator | sed -n 's/^[[:space:]]*PRODUCT_BUNDLE_IDENTIFIER = //p' | head -n 1 | tr -d '[:space:]')"
  if [[ -z "$APP_ID" ]]; then
    echo "Could not determine generated iOS bundle identifier." >&2
    exit 1
  fi
  xcrun simctl terminate "$DEVICE_ID" "$APP_ID" || true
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

# Phase two starts a fresh app process and reads the same on-disk preference.
flutter test integration_test/dashboard_preference_process_restart_test.dart \
  --dart-define=M21_PHASE=verify --reporter expanded -d "$DEVICE_ID"
