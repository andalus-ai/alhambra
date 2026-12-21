#!/usr/bin/env python3
"""Validate Alhambra's evidence-aware product composition profiles."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
PROFILE_FILE = Path("Docs/architecture/PRODUCT_COMPOSITION_PROFILES_M3.json")
GRAPH_FILE = Path("Docs/architecture/CAPABILITY_RELATIONSHIPS_M2.json")
STATUSES = {"documented-intent", "discovery-required", "blocked-source-review"}


def main() -> int:
    errors: list[str] = []
    try:
        profiles: Any = json.loads((ROOT / PROFILE_FILE).read_text(encoding="utf-8"))
        graph: Any = json.loads((ROOT / GRAPH_FILE).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    if not isinstance(profiles, dict) or profiles.get("schema_version") != 1:
        errors.append("profile file must be an object with schema_version 1")
        entries = []
    else:
        entries = profiles.get("profiles", [])
    if not isinstance(entries, list):
        errors.append("profiles must be an array")
        entries = []
    nodes = {item.get("id") for item in graph.get("nodes", []) if isinstance(item, dict)}
    ids: set[str] = set()
    for index, profile in enumerate(entries):
        prefix = f"profiles[{index}]"
        if not isinstance(profile, dict):
            errors.append(f"{prefix} must be an object")
            continue
        profile_id = profile.get("id")
        if not isinstance(profile_id, str) or not profile_id.strip() or profile_id in ids:
            errors.append(f"{prefix}.id must be non-empty and unique")
        else:
            ids.add(profile_id)
        if profile.get("status") not in STATUSES:
            errors.append(f"{prefix}.status must be one of {sorted(STATUSES)}")
        for field in ("name", "description"):
            if not isinstance(profile.get(field), str) or not profile[field].strip():
                errors.append(f"{prefix}.{field} must be a non-empty string")
        confirmed = profile.get("confirmed_nodes", [])
        if not isinstance(confirmed, list):
            errors.append(f"{prefix}.confirmed_nodes must be an array")
            confirmed = []
        for node_id in confirmed:
            if node_id not in nodes:
                errors.append(f"{prefix} references unknown graph node: {node_id!r}")
        if profile.get("status") == "documented-intent" and not confirmed:
            errors.append(f"{prefix}: documented-intent requires at least one confirmed graph node")
        if profile.get("status") != "documented-intent" and not profile.get("unresolved"):
            errors.append(f"{prefix}: unresolved must explain outstanding discovery/evidence gates")
        for field in ("lookup_terms", "host_responsibilities", "evidence"):
            values = profile.get(field)
            if not isinstance(values, list) or not values or any(not isinstance(v, str) or not v.strip() for v in values):
                errors.append(f"{prefix}.{field} must be a non-empty array of strings")
        for path in profile.get("evidence", []):
            if isinstance(path, str) and not (ROOT / path).is_file():
                errors.append(f"{prefix} evidence file does not exist: {path}")
    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print(f"Product composition profiles: {len(entries)} valid profiles.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
