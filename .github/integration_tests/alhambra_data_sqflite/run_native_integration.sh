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
TEST_DIR="$REPO_ROOT/.github/integration_tests/alhambra_data_sqflite"
HOST_PARENT="$(mktemp -d "${RUNNER_TEMP:-/tmp}/alhambra-sqflite-host.XXXXXX")"
HOST_DIR="$HOST_PARENT/host"
trap 'rm -rf "$HOST_PARENT"' EXIT

flutter create --platforms=android,ios --project-name alhambra_sqflite_host "$HOST_DIR"

python3 - "$HOST_DIR/pubspec.yaml" "$PACKAGE_PATH" "$HOST_PACKAGE_PATH" <<'PY'
from pathlib import Path
import sys

manifest = Path(sys.argv[1])
package_path = Path(sys.argv[2]).as_posix()
host_package_path = Path(sys.argv[3]).as_posix()
content = manifest.read_text()
dependency_anchor = "dependencies:\n  flutter:\n    sdk: flutter"
dependency_replacement = (
    dependency_anchor
    + "\n  alhambra_data_sqflite:\n    path: "
    + package_path
    + "\n  alhambra_plugin_host:\n    path: "
    + host_package_path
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
cp "$TEST_DIR/dashboard_preference_native_integration_test.dart" "$HOST_DIR/integration_test/"
cd "$HOST_DIR"
flutter pub get
flutter test integration_test --reporter expanded -d "$DEVICE_ID"
