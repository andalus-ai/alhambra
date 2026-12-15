#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <base-sha> <repository-path-prefix>..." >&2
  exit 2
fi

base_sha="$1"
shift

if [[ -z "$base_sha" || "$base_sha" == "0000000000000000000000000000000000000000" ]]; then
  base_sha="$(git rev-parse HEAD^)" || {
    echo "Unable to determine a comparison base SHA." >&2
    exit 2
  }
fi

mapfile -t changed_files < <(git diff --name-only "$base_sha" "$GITHUB_SHA" -- '*.dart')
checked=0
failed=0

for file in "${changed_files[@]}"; do
  for prefix in "$@"; do
    if [[ "$file" == "$prefix"* ]]; then
      checked=$((checked + 1))
      if ! dart format --output=none --set-exit-if-changed "$GITHUB_WORKSPACE/$file"; then
        failed=1
      fi
      break
    fi
  done
done

if [[ "$checked" -eq 0 ]]; then
  echo "No changed Dart files in the selected package boundaries."
else
  echo "Checked formatting for $checked changed Dart file(s)."
fi

exit "$failed"
