#!/usr/bin/env python3
"""Validate the evidence-backed Alhambra capability relationship graph."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
GRAPH = Path("Docs/architecture/CAPABILITY_RELATIONSHIPS_M2.json")
RELATION_TYPES = {
    "provides", "consumes", "composes", "depends_on", "replaces",
    "extends", "host_requires", "integrates_with",
}
CONFIDENCE = {"documented", "candidate", "review-required"}
NODE_KINDS = {"package", "module-family", "capability", "host", "adapter", "vertical-pack"}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    errors: list[str] = []
    try:
        graph: Any = json.loads((ROOT / GRAPH).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"{GRAPH}: cannot read valid JSON: {exc}", file=sys.stderr)
        return 1
    if not isinstance(graph, dict):
        print(f"{GRAPH}: root must be an object", file=sys.stderr)
        return 1
    if graph.get("schema_version") != 1:
        errors.append("schema_version must be 1")
    nodes = graph.get("nodes")
    edges = graph.get("relationships")
    if not isinstance(nodes, list):
        errors.append("nodes must be an array")
        nodes = []
    if not isinstance(edges, list):
        errors.append("relationships must be an array")
        edges = []

    node_ids: set[str] = set()
    for index, node in enumerate(nodes):
        prefix = f"nodes[{index}]"
        if not isinstance(node, dict):
            errors.append(f"{prefix} must be an object")
            continue
        node_id = node.get("id")
        if not isinstance(node_id, str) or not node_id.strip():
            errors.append(f"{prefix}.id must be a non-empty stable identifier")
        elif node_id in node_ids:
            errors.append(f"duplicate node id: {node_id}")
        else:
            node_ids.add(node_id)
        if node.get("kind") not in NODE_KINDS:
            errors.append(f"{prefix}.kind must be one of {sorted(NODE_KINDS)}")
        for field in ("name", "status", "owner", "catalog_ref"):
            if not isinstance(node.get(field), str) or not node[field].strip():
                errors.append(f"{prefix}.{field} must be a non-empty string")
        paths = node.get("paths")
        if not isinstance(paths, list) or not paths:
            errors.append(f"{prefix}.paths must be a non-empty array")
        else:
            for path in paths:
                if not isinstance(path, str) or not path.strip() or Path(path).is_absolute() or ".." in Path(path).parts:
                    errors.append(f"{prefix} contains an invalid repository-relative path: {path!r}")
                elif not (ROOT / path).exists():
                    errors.append(f"{prefix} references a missing path: {path}")
        evidence = node.get("evidence")
        if not isinstance(evidence, list) or not evidence:
            errors.append(f"{prefix}.evidence must cite at least one tracked repository path")
        else:
            for path in evidence:
                if not isinstance(path, str) or not (ROOT / path).is_file():
                    errors.append(f"{prefix}.evidence references a missing file: {path!r}")

    edge_ids: set[str] = set()
    for index, edge in enumerate(edges):
        prefix = f"relationships[{index}]"
        if not isinstance(edge, dict):
            errors.append(f"{prefix} must be an object")
            continue
        edge_id = edge.get("id")
        if not isinstance(edge_id, str) or not edge_id.strip():
            errors.append(f"{prefix}.id must be a non-empty stable identifier")
        elif edge_id in edge_ids:
            errors.append(f"duplicate relationship id: {edge_id}")
        else:
            edge_ids.add(edge_id)
        for field in ("from", "to"):
            target = edge.get(field)
            if target not in node_ids:
                errors.append(f"{prefix}.{field} references unknown node: {target!r}")
        if edge.get("type") not in RELATION_TYPES:
            errors.append(f"{prefix}.type must be one of {sorted(RELATION_TYPES)}")
        if edge.get("confidence") not in CONFIDENCE:
            errors.append(f"{prefix}.confidence must be one of {sorted(CONFIDENCE)}")
        if edge.get("status") not in {"documented", "candidate", "review-required"}:
            errors.append(f"{prefix}.status must be documented, candidate or review-required")
        evidence = edge.get("evidence")
        if not isinstance(evidence, list) or not evidence:
            errors.append(f"{prefix}.evidence must be a non-empty array")
            continue
        for item in evidence:
            if not isinstance(item, dict) or not isinstance(item.get("path"), str) or not item.get("claim"):
                errors.append(f"{prefix}.evidence entries require path and claim")
                continue
            path = item["path"]
            if Path(path).is_absolute() or ".." in Path(path).parts or not (ROOT / path).is_file():
                errors.append(f"{prefix}.evidence references a missing or invalid file: {path}")

    summary = {"nodes": len(nodes), "relationships": len(edges), "errors": len(errors), "valid": not errors}
    if args.json:
        print(json.dumps(summary, indent=2))
    else:
        print(f"Capability relationship graph: {len(nodes)} nodes, {len(edges)} relationships.")
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        if not errors:
            print("Capability relationship graph validation passed.")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
