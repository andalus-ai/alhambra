#!/usr/bin/env python3
"""Validate Alhambra's package manifest and source-only module catalogs."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
PACKAGE_CATALOG = Path("Docs/architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.json")
MODULE_CATALOG = Path("modules/catalog.json")
EXCLUDED_PARTS = {".git", ".dart_tool", "build"}


def load_json(path: Path, errors: list[str]) -> dict[str, Any] | None:
    try:
        value = json.loads((ROOT / path).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        errors.append(f"{path}: cannot read valid JSON: {exc}")
        return None
    if not isinstance(value, dict):
        errors.append(f"{path}: root must be a JSON object")
        return None
    return value


def discover_manifests() -> set[str]:
    return {
        path.relative_to(ROOT).as_posix()
        for path in ROOT.rglob("pubspec.yaml")
        if not any(part in EXCLUDED_PARTS for part in path.relative_to(ROOT).parts)
    }


def validate_packages(errors: list[str]) -> tuple[int, int]:
    catalog = load_json(PACKAGE_CATALOG, errors)
    if catalog is None:
        return 0, 0
    if catalog.get("schema_version") != 1:
        errors.append(f"{PACKAGE_CATALOG}: schema_version must be 1")
    entries = catalog.get("packages")
    if not isinstance(entries, list):
        errors.append(f"{PACKAGE_CATALOG}: packages must be an array")
        return 0, 0

    registered: list[str] = []
    for index, entry in enumerate(entries):
        prefix = f"{PACKAGE_CATALOG}: packages[{index}]"
        if not isinstance(entry, dict):
            errors.append(f"{prefix} must be an object")
            continue
        path = entry.get("path")
        if not isinstance(path, str) or not path.strip():
            errors.append(f"{prefix}.path must be a non-empty repository-relative path")
            continue
        registered.append(path)
        for field in ("ownership_layer", "logical_owner", "disposition", "evidence"):
            value = entry.get(field)
            if not isinstance(value, str) or not value.strip():
                errors.append(f"{prefix}.{field} must be a non-empty string")
        if Path(path).is_absolute() or ".." in Path(path).parts:
            errors.append(f"{prefix}.path must remain inside the repository")

    duplicates = sorted({path for path in registered if registered.count(path) > 1})
    for path in duplicates:
        errors.append(f"{PACKAGE_CATALOG}: duplicate package manifest registration: {path}")

    actual = discover_manifests()
    registered_set = set(registered)
    for path in sorted(actual - registered_set):
        errors.append(f"unregistered pubspec.yaml: {path}")
    for path in sorted(registered_set - actual):
        errors.append(f"stale package catalog path (manifest not found): {path}")

    declared_count = catalog.get("manifest_count")
    if declared_count != len(registered):
        errors.append(
            f"{PACKAGE_CATALOG}: manifest_count is {declared_count!r}, "
            f"but packages contains {len(registered)} entries"
        )
    return len(actual), len(registered)


def validate_modules(errors: list[str]) -> int:
    catalog = load_json(MODULE_CATALOG, errors)
    if catalog is None:
        return 0
    if catalog.get("schema_version") != 1:
        errors.append(f"{MODULE_CATALOG}: schema_version must be 1")
    entries = catalog.get("modules")
    if not isinstance(entries, list):
        errors.append(f"{MODULE_CATALOG}: modules must be an array")
        return 0

    ids: set[str] = set()
    names: set[str] = set()
    for index, entry in enumerate(entries):
        prefix = f"{MODULE_CATALOG}: modules[{index}]"
        if not isinstance(entry, dict):
            errors.append(f"{prefix} must be an object")
            continue
        module_id = entry.get("id")
        name = entry.get("name")
        status = entry.get("status")
        paths = entry.get("paths")
        if not isinstance(module_id, str) or not module_id.strip():
            errors.append(f"{prefix}.id must be a non-empty stable identifier")
        elif module_id in ids:
            errors.append(f"{MODULE_CATALOG}: duplicate module id: {module_id}")
        else:
            ids.add(module_id)
        if not isinstance(name, str) or not name.strip():
            errors.append(f"{prefix}.name must be a non-empty string")
        elif name in names:
            errors.append(f"{MODULE_CATALOG}: duplicate module name: {name}")
        else:
            names.add(name)
        if status not in {"present", "source-absent", "review-required"}:
            errors.append(f"{prefix}.status must be present, source-absent or review-required")
        if not isinstance(paths, list) or not paths or any(
            not isinstance(path, str) or not path.strip() for path in paths
        ):
            errors.append(f"{prefix}.paths must be a non-empty array of repository-relative paths")
            continue
        for path in paths:
            candidate = Path(path)
            if candidate.is_absolute() or ".." in candidate.parts:
                errors.append(f"{prefix}: path must remain inside repository: {path}")
                continue
            exists = (ROOT / candidate).is_dir()
            source_suffixes = {
                ".dart", ".yaml", ".yml", ".json", ".kt", ".swift", ".java",
                ".rs", ".ts", ".tsx", ".js", ".py", ".gradle", ".toml",
            }
            has_source = exists and any(
                child.is_file() and child.suffix.lower() in source_suffixes
                for child in (ROOT / candidate).rglob("*")
                if not any(part in EXCLUDED_PARTS for part in child.relative_to(ROOT).parts)
            )
            if status == "present" and not exists:
                errors.append(f"{prefix}: registered module directory does not exist: {path}")
            if status == "source-absent" and has_source:
                errors.append(
                    f"{prefix}: source-absent path now contains source files; reconcile catalog status and module docs: {path}"
                )
            if status == "review-required" and not isinstance(entry.get("review_note"), str):
                errors.append(f"{prefix}.review_note is required for review-required entries")
        for field in ("classification", "owner", "purpose", "documentation"):
            value = entry.get(field)
            if not isinstance(value, str) or not value.strip():
                errors.append(f"{prefix}.{field} must be a non-empty string")
    return len(entries)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", action="store_true", help="Print a machine-readable validation summary.")
    args = parser.parse_args()

    errors: list[str] = []
    discovered, registered = validate_packages(errors)
    module_count = validate_modules(errors)
    summary = {
        "package_manifests_discovered": discovered,
        "package_manifests_registered": registered,
        "source_only_module_entries": module_count,
        "error_count": len(errors),
        "valid": not errors,
    }
    if args.json:
        print(json.dumps(summary, indent=2))
    else:
        print(
            f"Package catalog: {registered} registered / {discovered} discovered manifests; "
            f"{module_count} source-only module entries."
        )
        if errors:
            for error in errors:
                print(f"ERROR: {error}", file=sys.stderr)
        else:
            print("Package and module catalog validation passed.")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
