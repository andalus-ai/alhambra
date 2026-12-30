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

# Add a test-only Android channel that signals when the integration test
# is ready for the runner to background and foreground the installed app.
ANDROID_ACTIVITY="$HOST_DIR/android/app/src/main/kotlin/com/example/alhambra_sqflite_host/MainActivity.kt"
mkdir -p "$(dirname "$ANDROID_ACTIVITY")"
cat > "$ANDROID_ACTIVITY" <<'KOTLIN'
package com.example.alhambra_sqflite_host

import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "alhambra/sqflite_lifecycle_test"
        ).setMethodCallHandler { call, result ->
            if (call.method == "readyForExternalBackground") {
                Log.i("ALHAMBRA_LIFECYCLE", "READY_FOR_BACKGROUND")
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
KOTLIN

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
cp "$TEST_DIR/sqflite_android_interrupted_transaction_kill_test.dart" "$HOST_DIR/integration_test/"
cp "$TEST_DIR/sqflite_android_repeated_recovery_test.dart" "$HOST_DIR/integration_test/"
cd "$HOST_DIR"
flutter pub get

# Retain the M20 low-level and preference-store conformance checks.
flutter test integration_test/sqflite_native_integration_test.dart --reporter expanded -d "$DEVICE_ID"
flutter test integration_test/sqflite_app_lifecycle_resume_test.dart --reporter expanded -d "$DEVICE_ID"
if [[ "$(uname -s)" == "Darwin" ]]; then
  # The test is intentionally skipped on iOS; M32 covers iOS framework
  # lifecycle notifications but not OS-driven background/foreground.
  flutter test integration_test/sqflite_android_background_resume_test.dart --reporter expanded -d "$DEVICE_ID"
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

  adb -s "$DEVICE_ID" logcat -c -s ALHAMBRA_LIFECYCLE:I
  LIFECYCLE_LOG="$HOST_PARENT/android-background-resume.log"
  flutter test integration_test/sqflite_android_background_resume_test.dart \
    --reporter expanded -d "$DEVICE_ID" >"$LIFECYCLE_LOG" 2>&1 &
  TEST_PID=$!
  READY=0
  for attempt in $(seq 1 90); do
    if adb -s "$DEVICE_ID" logcat -d -s ALHAMBRA_LIFECYCLE:I | grep -q "READY_FOR_BACKGROUND"; then
      READY=1
      break
    fi
    if ! kill -0 "$TEST_PID" 2>/dev/null; then
      cat "$LIFECYCLE_LOG"
      exit 1
    fi
    sleep 1
  done
  if [[ "$READY" -ne 1 ]]; then
    kill "$TEST_PID" 2>/dev/null || true
    cat "$LIFECYCLE_LOG"
    echo "Integration app did not reach the background-transition checkpoint." >&2
    exit 1
  fi

  adb -s "$DEVICE_ID" shell input keyevent KEYCODE_HOME
  sleep 2
  adb -s "$DEVICE_ID" shell monkey -p "$APP_ID" 1
  if ! wait "$TEST_PID"; then
    cat "$LIFECYCLE_LOG"
    exit 1
  fi
  cat "$LIFECYCLE_LOG"
fi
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

# M35 is Android-only: kill the process while a native transaction is open.
if [[ "$(uname -s)" != "Darwin" ]]; then
  GRADLE_FILE="$HOST_DIR/android/app/build.gradle"
  if [[ ! -f "$GRADLE_FILE" ]]; then
    GRADLE_FILE="$HOST_DIR/android/app/build.gradle.kts"
  fi
  APP_ID="$(grep -Eho 'applicationId[[:space:]]*=?[[:space:]]*"[^"]+"' "$GRADLE_FILE" | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')"
  if [[ -z "$APP_ID" ]]; then
    echo "Could not determine generated Android application ID for M35." >&2
    exit 1
  fi

  adb -s "$DEVICE_ID" logcat -c -s ALHAMBRA_LIFECYCLE:I
  flutter test integration_test/sqflite_android_interrupted_transaction_kill_test.dart \
    --dart-define=M35_PHASE=write --reporter expanded -d "$DEVICE_ID" \
    >"$HOST_PARENT/android-interrupted-transaction-write.log" 2>&1 &
  M35_TEST_PID=$!
  M35_READY=0
  for attempt in $(seq 1 90); do
    if adb -s "$DEVICE_ID" logcat -d -s ALHAMBRA_LIFECYCLE:I | grep -q "READY_FOR_BACKGROUND"; then
      M35_READY=1
      break
    fi
    if ! kill -0 "$M35_TEST_PID" 2>/dev/null; then
      cat "$HOST_PARENT/android-interrupted-transaction-write.log"
      exit 1
    fi
    sleep 1
  done
  if [[ "$M35_READY" -ne 1 ]]; then
    kill "$M35_TEST_PID" 2>/dev/null || true
    cat "$HOST_PARENT/android-interrupted-transaction-write.log"
    echo "M35 transaction did not reach the pre-commit checkpoint." >&2
    exit 1
  fi

  adb -s "$DEVICE_ID" shell input keyevent KEYCODE_HOME
  sleep 2
  adb -s "$DEVICE_ID" shell am force-stop "$APP_ID"
  if adb -s "$DEVICE_ID" shell pidof "$APP_ID" >/dev/null 2>&1; then
    echo "M35 Android process remained alive after force-stop." >&2
    exit 1
  fi
  wait "$M35_TEST_PID" 2>/dev/null || true

  flutter test integration_test/sqflite_android_interrupted_transaction_kill_test.dart \
    --dart-define=M35_PHASE=verify --reporter expanded -d "$DEVICE_ID"
fi


# M37 repeats the interrupted-transaction recovery cycle on Android only.
# Each verification launch confirms the prior cycle's committed recovery row
# and the absence of the mutation interrupted in the immediately prior cycle.
if [[ "$(uname -s)" != "Darwin" ]]; then
  for cycle in 1 2 3; do
    adb -s "$DEVICE_ID" logcat -c -s ALHAMBRA_LIFECYCLE:I
    M37_LOG="$HOST_PARENT/android-repeated-recovery-cycle-${cycle}.log"
    flutter test integration_test/sqflite_android_repeated_recovery_test.dart \
      --dart-define=M37_PHASE=write-${cycle} --reporter expanded -d "$DEVICE_ID" \
      >"$M37_LOG" 2>&1 &
    M37_TEST_PID=$!
    M37_READY=0
    for attempt in $(seq 1 90); do
      if adb -s "$DEVICE_ID" logcat -d -s ALHAMBRA_LIFECYCLE:I | grep -q "READY_FOR_BACKGROUND"; then
        M37_READY=1
        break
      fi
      if ! kill -0 "$M37_TEST_PID" 2>/dev/null; then
        cat "$M37_LOG"
        exit 1
      fi
      sleep 1
    done
    if [[ "$M37_READY" -ne 1 ]]; then
      kill "$M37_TEST_PID" 2>/dev/null || true
      cat "$M37_LOG"
      echo "M37 cycle ${cycle} did not reach its pre-commit checkpoint." >&2
      exit 1
    fi

    adb -s "$DEVICE_ID" shell input keyevent KEYCODE_HOME
    sleep 2
    adb -s "$DEVICE_ID" shell am force-stop "$APP_ID"
    if adb -s "$DEVICE_ID" shell pidof "$APP_ID" >/dev/null 2>&1; then
      echo "M37 Android process remained alive after force-stop in cycle ${cycle}." >&2
      exit 1
    fi
    wait "$M37_TEST_PID" 2>/dev/null || true

    flutter test integration_test/sqflite_android_repeated_recovery_test.dart \
      --dart-define=M37_PHASE=verify-${cycle} --reporter expanded -d "$DEVICE_ID"
  done
fi
