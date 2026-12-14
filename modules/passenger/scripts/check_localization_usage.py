#!/usr/bin/env python3
"""Enforce generated, context-scoped localization in Passenger."""

from pathlib import Path
import sys

ROOTS = (Path("lib"), Path("test"))
FORBIDDEN = (
    "ref.tr(",
    "widgetRef.tr(",
    "WidgetRef.tr(",
    "localization/app_strings.dart",
    "localization/locale_provider.dart",
)
REMOVED_FILES = (
    Path("lib/localization/app_strings.dart"),
    Path("lib/localization/locale_provider.dart"),
)


def main() -> int:
    violations: list[str] = []
    for root in ROOTS:
        if not root.exists():
            continue
        for path in sorted(root.rglob("*.dart")):
            source = path.read_text(encoding="utf-8")
            for token in FORBIDDEN:
                if token in source:
                    violations.append(f"{path}: forbidden legacy localization reference {token!r}")

    for path in REMOVED_FILES:
        if path.exists():
            violations.append(f"{path}: retired compatibility file must not be restored")

    if violations:
        print("Passenger must use generated, context-scoped localization:")
        print("\\n".join(violations))
        return 1

    print("Passenger localization compatibility facade is fully retired.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
