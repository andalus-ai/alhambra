#!/usr/bin/env python3
"""Reject new Passenger presentation dependencies on the legacy translation facade."""

from pathlib import Path
import sys

ROOTS = (Path("lib/screens"), Path("lib/widgets"))
FORBIDDEN = ("ref.tr(", "widgetRef.tr(", "WidgetRef.tr(")


def main() -> int:
    violations: list[str] = []
    for root in ROOTS:
        if not root.exists():
            continue
        for path in sorted(root.rglob("*.dart")):
            source = path.read_text(encoding="utf-8")
            for token in FORBIDDEN:
                if token in source:
                    violations.append(f"{path}: legacy localization call {token!r}")
    if violations:
        print("Legacy Passenger localization calls are not allowed in presentation code:")
        print("\n".join(violations))
        return 1
    print("Passenger presentation code uses generated, context-scoped localization.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
