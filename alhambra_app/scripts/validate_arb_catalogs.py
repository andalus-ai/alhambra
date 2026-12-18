#!/usr/bin/env python3
"""Validate a Flutter ARB catalog's locale tags, keys and placeholder contracts."""

from __future__ import annotations

import json
import sys
from pathlib import Path


def load(path: Path) -> dict:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"{path}: {error}") from error
    if not isinstance(value, dict):
        raise ValueError(f"{path}: ARB root must be a JSON object")
    return value


def messages(arb: dict) -> set[str]:
    return {key for key in arb if not key.startswith("@")}


def placeholder_contract(arb: dict, key: str) -> dict:
    metadata = arb.get(f"@{key}", {})
    placeholders = metadata.get("placeholders", {}) if isinstance(metadata, dict) else {}
    if not isinstance(placeholders, dict):
        raise ValueError(f"@{key}.placeholders must be an object")
    return {
        name: details.get("type", "Object")
        for name, details in placeholders.items()
        if isinstance(details, dict)
    }


def validate(directory: Path, template_name: str) -> None:
    template_path = directory / template_name
    template = load(template_path)
    expected_locale = template_name.removesuffix(".arb").rsplit("_", 1)[-1]
    if template.get("@@locale") != expected_locale:
        raise ValueError(f"{template_path}: @@locale must be {expected_locale!r}")

    expected_keys = messages(template)
    files = sorted(directory.glob("*.arb"))
    if not files:
        raise ValueError(f"No ARB files found in {directory}")

    errors: list[str] = []
    for path in files:
        arb = load(path)
        locale = path.stem.rsplit("_", 1)[-1]
        if arb.get("@@locale") != locale:
            errors.append(f"{path.name}: @@locale must be {locale!r}")

        actual_keys = messages(arb)
        missing = sorted(expected_keys - actual_keys)
        extra = sorted(actual_keys - expected_keys)
        if missing:
            errors.append(f"{path.name}: missing keys: {', '.join(missing)}")
        if extra:
            errors.append(f"{path.name}: unexpected keys: {', '.join(extra)}")

        for key in expected_keys & actual_keys:
            if placeholder_contract(template, key) != placeholder_contract(arb, key):
                errors.append(f"{path.name}: placeholder contract differs for {key!r}")

    if errors:
        raise ValueError("\n".join(errors))
    print(f"Validated {len(files)} ARB catalogs against {template_name}.")


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    catalog_dir = root / "lib" / "config" / "translations"
    try:
        validate(catalog_dir, "app_en.arb")
    except ValueError as error:
        print(error, file=sys.stderr)
        sys.exit(1)
