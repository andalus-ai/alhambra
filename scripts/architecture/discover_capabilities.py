#!/usr/bin/env python3
"""Search Alhambra's canonical package/module catalogs and relationship graph.

This is a discovery aid, not a dependency solver or plugin-readiness oracle.
Only explicit graph edges are reported as relationships.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
PACKAGE_CATALOG = Path("Docs/architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.json")
MODULE_CATALOG = Path("modules/catalog.json")
RELATIONSHIP_GRAPH = Path("Docs/architecture/CAPABILITY_RELATIONSHIPS_M2.json")
PROFILE_CATALOG = Path("Docs/architecture/PRODUCT_COMPOSITION_PROFILES_M3.json")


def load(path: Path) -> dict[str, Any]:
    value = json.loads((ROOT / path).read_text(encoding="utf-8"))
    if not isinstance(value, dict):
        raise ValueError(f"{path}: expected a JSON object")
    return value


def searchable(value: Any) -> str:
    if isinstance(value, dict):
        return " ".join(searchable(v) for v in value.values())
    if isinstance(value, list):
        return " ".join(searchable(v) for v in value)
    return str(value)


def discover(query: str, kind: str) -> dict[str, list[dict[str, Any]]]:
    packages = load(PACKAGE_CATALOG).get("packages", [])
    modules = load(MODULE_CATALOG).get("modules", [])
    graph = load(RELATIONSHIP_GRAPH)
    nodes = graph.get("nodes", [])
    needle = query.casefold().strip()

    def matches(item: dict[str, Any]) -> bool:
        return not needle or needle in searchable(item).casefold()

    result: dict[str, list[dict[str, Any]]] = {"packages": [], "modules": [], "graph_nodes": []}
    if kind in {"all", "package"}:
        result["packages"] = [item for item in packages if matches(item)]
    if kind in {"all", "module"}:
        result["modules"] = [item for item in modules if matches(item)]
    if kind == "all":
        result["graph_nodes"] = [item for item in nodes if matches(item)]
    return result


def related(node_id: str, relation_types: set[str], include_candidates: bool) -> list[dict[str, Any]]:
    graph = load(RELATIONSHIP_GRAPH)
    known = {node.get("id") for node in graph.get("nodes", [])}
    if node_id not in known:
        raise ValueError(f"Unknown graph node ID: {node_id}")
    edges = []
    for edge in graph.get("relationships", []):
        if edge.get("from") != node_id and edge.get("to") != node_id:
            continue
        if relation_types and edge.get("type") not in relation_types:
            continue
        if not include_candidates and (
            edge.get("status") != "documented" or edge.get("confidence") != "documented"
        ):
            continue
        edges.append(edge)
    return edges


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--search", default="", help="Case-insensitive search across catalog metadata.")
    parser.add_argument("--kind", choices=("all", "package", "module"), default="all")
    parser.add_argument("--profile", metavar="PROFILE_ID", help="Show a product composition planning profile.")
    parser.add_argument("--related-to", metavar="NODE_ID", help="Show graph edges touching a stable node ID.")
    parser.add_argument(
        "--relation-type", action="append", default=[],
        choices=("provides", "consumes", "composes", "depends_on", "replaces", "extends", "host_requires", "integrates_with"),
        help="Filter --related-to edges; may be repeated.",
    )
    parser.add_argument("--include-candidates", action="store_true", help="Include candidate/review-required graph edges.")
    parser.add_argument("--json", action="store_true", help="Emit machine-readable JSON.")
    args = parser.parse_args()

    try:
        results = discover(args.search, args.kind)
        edges = related(args.related_to, set(args.relation_type), args.include_candidates) if args.related_to else []
        profile = None
        if args.profile:
            profiles = load(PROFILE_CATALOG).get("profiles", [])
            profile = next((item for item in profiles if item.get("id") == args.profile), None)
            if profile is None:
                raise ValueError(f"Unknown composition profile: {args.profile}")
    except (OSError, json.JSONDecodeError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2

    payload = {
        "query": args.search,
        "kind": args.kind,
        "results": results,
        "related_to": args.related_to,
        "relationships": edges,
        "profile": profile,
        "limitations": [
            "Package inventory classifications are provisional and are not proof of runtime reachability or plugin readiness.",
            "Only relationships explicitly recorded in the graph are returned; missing edges mean unknown, not necessarily absent.",
            "This tool does not resolve transitive package dependencies, install packages, activate plugins or certify a product profile.",
        ],
    }
    if args.json:
        print(json.dumps(payload, indent=2))
        return 0

    total = sum(len(items) for items in results.values())
    print(f"Catalog discovery: {total} matching entries")
    for section, title in (("packages", "Packages"), ("modules", "Source-only modules"), ("graph_nodes", "Relationship graph nodes")):
        if not results[section]:
            continue
        print(f"\n{title}:")
        for item in results[section]:
            label = item.get("path") or item.get("name") or item.get("id")
            owner = item.get("logical_owner") or item.get("owner") or "owner not recorded"
            classification = item.get("ownership_layer") or item.get("classification") or item.get("kind", "")
            print(f"- {label} | owner: {owner} | classification: {classification}")
    if profile:
        print(f"\nComposition profile: {profile['name']} [{profile['status']}]")
        print(profile["description"])
        if profile.get("confirmed_nodes"):
            print("Confirmed graph nodes: " + ", ".join(profile["confirmed_nodes"]))
        print("Discovery terms: " + ", ".join(profile.get("lookup_terms", [])))
        for item in profile.get("unresolved", []):
            print("Unresolved: " + item)
    if args.related_to:
        print(f"\nRelationships touching {args.related_to}:")
        if not edges:
            print("- No matching documented edges found; this is not proof that no relationship exists.")
        for edge in edges:
            print(f"- {edge['from']} --{edge['type']}--> {edge['to']} [{edge.get('confidence')}]")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
