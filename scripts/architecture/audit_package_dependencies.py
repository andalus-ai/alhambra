#!/usr/bin/env python3
"""Audit declared Dart package dependencies against literal source imports.

This consumes the existing evidence-oriented source scanner. It does not use a
Dart analyzer and deliberately reports lexical findings as review candidates.
"""
from __future__ import annotations

import argparse
import json
from collections import defaultdict
from pathlib import Path
from typing import Any

from source_dependency_graph import scan


def package_owner(path: str, packages: dict[str, dict[str, Any]]) -> str | None:
    matches = []
    for name, item in packages.items():
        directory = item["directory"].rstrip("/")
        if path == directory or path.startswith(directory + "/"):
            matches.append((len(directory), name))
    return max(matches)[1] if matches else None


def is_production_source(path: str) -> bool:
    parts = Path(path).parts
    return "lib" in parts or "bin" in parts


def is_test_source(path: str) -> bool:
    parts = Path(path).parts
    return any(part in {"test", "tests", "tool", "benchmark", "benchmarks"} for part in parts)


def strongly_connected_components(graph: dict[str, set[str]]) -> list[list[str]]:
    index = 0
    indices: dict[str, int] = {}
    lowlinks: dict[str, int] = {}
    stack: list[str] = []
    on_stack: set[str] = set()
    components: list[list[str]] = []

    def visit(node: str) -> None:
        nonlocal index
        indices[node] = lowlinks[node] = index
        index += 1
        stack.append(node)
        on_stack.add(node)
        for neighbor in sorted(graph.get(node, set())):
            if neighbor not in indices:
                visit(neighbor)
                lowlinks[node] = min(lowlinks[node], lowlinks[neighbor])
            elif neighbor in on_stack:
                lowlinks[node] = min(lowlinks[node], indices[neighbor])
        if lowlinks[node] == indices[node]:
            component = []
            while True:
                member = stack.pop()
                on_stack.remove(member)
                component.append(member)
                if member == node:
                    break
            if len(component) > 1 or node in graph.get(node, set()):
                components.append(sorted(component))

    for node in sorted(graph):
        if node not in indices:
            visit(node)
    return sorted(components)


def audit(root: Path) -> dict[str, Any]:
    graph = scan(root)
    packages = {item["name"]: item for item in graph["packages"]}
    file_nodes = {item["id"]: item for item in graph["nodes"] if item["kind"] == "dart-source"}
    declared: dict[str, set[str]] = {}
    for name, item in packages.items():
        sections = item.get("dependency_sections", {})
        declared[name] = set()
        for section in ("dependencies", "dependency_overrides"):
            declared[name].update((sections.get(section) or {}).keys())

    observed: dict[str, set[str]] = defaultdict(set)
    source_edges: list[dict[str, Any]] = []
    undeclared: list[dict[str, Any]] = []
    for edge in graph["edges"]:
        if not edge.get("directive", "").startswith(("import", "export")):
            continue
        source = file_nodes.get(edge["from"])
        if not source or not source.get("owner", "").startswith("package:") or is_test_source(source["path"]):
            continue
        source_package = source["owner"].removeprefix("package:")
        uri = edge.get("uri", "")
        if not uri.startswith("package:"):
            continue
        imported_package = uri[len("package:"):].split("/", 1)[0]
        if imported_package == source_package:
            continue
        target = edge.get("to", "")
        target_node = file_nodes.get(target)
        target_package = (
            target_node["owner"].removeprefix("package:")
            if target_node and target_node.get("owner", "").startswith("package:")
            else imported_package if imported_package in packages else None
        )
        if target_package:
            observed[source_package].add(target_package)
            source_edges.append({
                "from": source_package, "to": target_package,
                "source": source["path"], "uri": uri, "line": edge.get("line"),
                "status": edge.get("status", "resolved"),
            })
        elif is_production_source(source["path"]) and imported_package not in declared.get(source_package, set()):
            undeclared.append({
                "package": source_package, "dependency": imported_package,
                "source": source["path"], "uri": uri, "line": edge.get("line"),
                "finding": "production-import-not-declared",
            })

    # Compare only production imports with runtime dependencies. Test/tool imports
    # are intentionally not used to produce hard findings in this audit.
    for edge in source_edges:
        source_path = edge["source"]
        if is_production_source(source_path) and edge["to"] not in declared.get(edge["from"], set()):
            undeclared.append({
                "package": edge["from"], "dependency": edge["to"],
                "source": source_path, "uri": edge["uri"], "line": edge["line"],
                "finding": "production-import-not-declared",
            })

    observed_graph = {name: set(targets) for name, targets in observed.items()}
    for name in packages:
        observed_graph.setdefault(name, set())
    cycles = strongly_connected_components(observed_graph)

    unused: list[dict[str, str]] = []
    for name, item in packages.items():
        runtime = set((item.get("dependency_sections", {}).get("dependencies") or {}).keys())
        used = observed.get(name, set())
        for dependency in sorted(runtime - used):
            unused.append({
                "package": name, "dependency": dependency,
                "finding": "declared-runtime-dependency-not-seen-in-scanned-imports",
            })

    return {
        "schemaVersion": 1,
        "scanner": "scripts/architecture/audit_package_dependencies.py",
        "evidenceMode": "literal-import-export; manual-review-required",
        "summary": {
            "packageCount": len(packages),
            "observedPackageEdgeCount": len(source_edges),
            "undeclaredProductionImportCount": len(undeclared),
            "observedDependencyCycleCount": len(cycles),
            "unusedRuntimeDependencyCandidateCount": len(unused),
            "scannerErrorCount": len(graph["errors"]),
        },
        "observedDependencies": sorted(source_edges, key=lambda x: (x["from"], x["to"], x["source"], x["line"] or 0)),
        "undeclaredProductionImports": sorted(undeclared, key=lambda x: (x["package"], x["dependency"], x["source"], x["line"] or 0)),
        "observedDependencyCycles": cycles,
        "unusedRuntimeDependencyCandidates": unused,
        "scannerErrors": graph["errors"],
        "limitations": [
            "Literal URI scanning is not a Dart AST or analyzer and may miss unusual syntax or generated code.",
            "Conditional import alternatives are recorded as separate lexical edges, not evaluated per platform.",
            "Only lib/ and bin/ imports are checked for undeclared production dependencies; tests, tools and benchmarks are excluded from that check.",
            "Unused dependency candidates are advisory because dependencies may be used by generated code, annotations, builders or runtime tooling.",
            "Observed imports do not prove runtime reachability, plugin activation, public API stability or semantic ownership.",
            "Package cycles are computed from observed package import/export edges only; manifest-only cycles require separate review."
        ],
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json-output", type=Path)
    parser.add_argument("--strict", action="store_true", help="fail on undeclared production imports or observed package cycles")
    args = parser.parse_args()
    result = audit(args.root)
    if args.json_output:
        args.json_output.parent.mkdir(parents=True, exist_ok=True)
        args.json_output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        args.json_output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    for finding in result["undeclaredProductionImports"]:
        print("UNDECLARED: " + json.dumps(finding, sort_keys=True))
    for cycle in result["observedDependencyCycles"]:
        print("CYCLE: " + " -> ".join(cycle))
    for error in result["scannerErrors"]:
        print("SCANNER ERROR: " + error)
    if result["scannerErrors"]:
        return 1
    if args.strict and (result["undeclaredProductionImports"] or result["observedDependencyCycles"]):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
