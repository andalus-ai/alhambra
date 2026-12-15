#!/usr/bin/env python3
"""Validate Passenger-owned ARB catalogs before Flutter code generation."""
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

def keys(arb: dict) -> set[str]:
    return {key for key in arb if not key.startswith("@")}

def placeholders(arb: dict, key: str) -> dict[str, str]:
    metadata = arb.get(f"@{key}", {})
    if not isinstance(metadata, dict):
        raise ValueError(f"@{key} metadata must be an object")
    values = metadata.get("placeholders", {})
    if not isinstance(values, dict):
        raise ValueError(f"@{key}.placeholders must be an object")
    result = {}
    for name, details in values.items():
        if not isinstance(details, dict):
            raise ValueError(f"@{key}.placeholders.{name} must be an object")
        result[name] = str(details.get("type", "Object"))
    return result

def validate(directory: Path, template_name: str) -> None:
    template_path = directory / template_name
    template = load(template_path)
    template_locale = template_name.removesuffix(".arb").rsplit("_", 1)[-1]
    if template.get("@@locale") != template_locale:
        raise ValueError(f"{template_path}: @@locale must be {template_locale!r}")
    expected = keys(template)
    if not expected:
        raise ValueError(f"{template_path}: template contains no messages")
    files = sorted(directory.glob("passenger_*.arb"))
    if not files:
        raise ValueError(f"No Passenger ARB catalogs found in {directory}")
    errors = []
    for path in files:
        arb = load(path)
        locale = path.stem.removeprefix("passenger_")
        if arb.get("@@locale") != locale:
            errors.append(f"{path.name}: @@locale must be {locale!r}")
        actual = keys(arb)
        missing, extra = sorted(expected - actual), sorted(actual - expected)
        if missing:
            errors.append(f"{path.name}: missing keys: {', '.join(missing)}")
        if extra:
            errors.append(f"{path.name}: unexpected keys: {', '.join(extra)}")
        for key in expected & actual:
            if not isinstance(arb[key], str) or not arb[key]:
                errors.append(f"{path.name}: {key!r} must be a non-empty string")
                continue
            try:
                if placeholders(template, key) != placeholders(arb, key):
                    errors.append(f"{path.name}: placeholder contract differs for {key!r}")
            except ValueError as error:
                errors.append(f"{path.name}: {error}")
    if errors:
        raise ValueError("\n".join(errors))
    print(f"Validated {len(files)} Passenger ARB catalogs with {len(expected)} messages each.")

if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    try:
        validate(root / "lib" / "localization" / "arb", "passenger_en.arb")
    except ValueError as error:
        print(error, file=sys.stderr)
        sys.exit(1)
