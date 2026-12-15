#!/usr/bin/env python3
"""Derive Finance ownership, optionality and package-cycle evidence from source graph JSON.

This is a policy/reporting layer over source_dependency_graph.py, not a Dart parser.
It intentionally reports policy candidates instead of silently rewriting dependencies.
"""
from __future__ import annotations

import argparse
import json
from collections import defaultdict
from pathlib import Path
from typing import Any

FINANCE_PREFIX = "modules/finance/"
OPTIONAL_CONSUMER_PREFIXES = ("modules/project/", "modules/commerce/")


def _package_paths(graph: dict[str, Any]) -> dict[str, str]:
    return {
        "package:" + package["name"]: package.get("directory", "")
        for package in graph.get("packages", [])
    }


def _owner_for_node(
    node_id: str,
    nodes: dict[str, dict[str, Any]],
    package_paths: dict[str, str],
) -> tuple[str, str]:
    node = nodes.get(node_id, {})
    if node.get("kind") == "dart-source":
        path = node.get("path", "")
        return node.get("owner", "unknown"), path
    if node.get("kind") == "dart-package":
        path = package_paths.get(node_id, "")
        return node_id, path
    return node_id.split(":", 1)[0] if ":" in node_id else "unknown", ""


def _is_finance(owner: str, path: str) -> bool:
    return path.startswith(FINANCE_PREFIX) or owner.startswith("package:") and path.startswith(FINANCE_PREFIX)


def _package_cycles(graph: dict[str, Any]) -> list[list[str]]:
    package_ids = {"package:" + item["name"] for item in graph.get("packages", [])}
    adjacency: dict[str, set[str]] = {item: set() for item in package_ids}
    for edge in graph.get("edges", []):
        if edge.get("directive", "").startswith("pubspec_") and edge.get("status") == "resolved":
            source, target = edge.get("from"), edge.get("to")
            if source in package_ids and target in package_ids:
                adjacency[source].add(target)

    cycles: set[tuple[str, ...]] = set()
    visited: set[str] = set()
    stack: list[str] = []
    active: set[str] = set()

    def visit(node: str) -> None:
        if node in active:
            start = stack.index(node)
            cycle = stack[start:] + [node]
            rotations = [tuple(cycle[i:-1] + cycle[:i] + [cycle[i]]) for i in range(len(cycle) - 1)]
            cycles.add(min(rotations))
            return
        if node in visited:
            return
        active.add(node)
        stack.append(node)
        for target in sorted(adjacency.get(node, ())):
            visit(target)
        stack.pop()
        active.remove(node)
        visited.add(node)

    for node in sorted(package_ids):
        visit(node)
    return [list(cycle) for cycle in sorted(cycles)]


def audit(graph: dict[str, Any]) -> dict[str, Any]:
    nodes = {item["id"]: item for item in graph.get("nodes", [])}
    package_paths = _package_paths(graph)
    finance_edges = []
    cross_owner_edges = []
    optionality_candidates = []
    unresolved_finance_edges = []

    for edge in graph.get("edges", []):
        source_owner, source_path = _owner_for_node(edge.get("from", ""), nodes, package_paths)
        target_owner, target_path = _owner_for_node(edge.get("to", ""), nodes, package_paths)
        source_finance = _is_finance(source_owner, source_path)
        target_finance = _is_finance(target_owner, target_path)
        record = {
            **edge,
            "sourceOwner": source_owner,
            "sourcePath": source_path,
            "targetOwner": target_owner,
            "targetPath": target_path,
        }
        if source_finance or target_finance:
            finance_edges.append(record)
            if edge.get("status") != "resolved":
                unresolved_finance_edges.append(record)
        if source_owner != target_owner and source_path and target_path:
            cross_owner_edges.append(record)

        if target_finance and source_path.startswith(OPTIONAL_CONSUMER_PREFIXES):
            optionality_candidates.append({
                **record,
                "policy": "project-commerce-finance-optionality",
                "reason": "Project and Commerce source should not require Finance by default; confirm whether this is an intentional optional adapter/composition seam.",
            })

    by_source: dict[str, int] = defaultdict(int)
    by_target: dict[str, int] = defaultdict(int)
    for edge in finance_edges:
        by_source[edge["sourceOwner"]] += 1
        by_target[edge["targetOwner"]] += 1

    cycles = _package_cycles(graph)
    return {
        "schemaVersion": 1,
        "scanner": "scripts/architecture/finance_dependency_audit.py",
        "sourceScannerMode": graph.get("scannerMode", "unknown"),
        "scope": "Finance-touching literal Dart URI and pubspec dependency edges",
        "summary": {
            "financeEdgeCount": len(finance_edges),
            "crossOwnerEdgeCount": len(cross_owner_edges),
            "optionalityCandidateCount": len(optionality_candidates),
            "unresolvedFinanceEdgeCount": len(unresolved_finance_edges),
            "packageCycleCount": len(cycles),
        },
        "financeEdges": finance_edges,
        "crossOwnerEdges": cross_owner_edges,
        "optionalityCandidates": optionality_candidates,
        "unresolvedFinanceEdges": unresolved_finance_edges,
        "packageDependencyCycles": cycles,
        "countsBySourceOwner": dict(sorted(by_source.items())),
        "countsByTargetOwner": dict(sorted(by_target.items())),
        "limitations": [
            "Derived from a lexical URI scanner, not a Dart AST, compiler graph or runtime call graph.",
            "Conditional/dynamic imports, reflection, generated registrations and string-based routes need manual review.",
            "A source reference is not proof of runtime reachability; optionality candidates require human disposition.",
            "No detected edge is not proof of no dynamic integration or external consumer.",
            "Package cycles include resolved path pubspec dependencies only; external package and runtime cycles are outside this graph.",
            "Persisted keys, database schemas, backups, downstream consumers and semantic domain ownership require separate review.",
        ],
    }


def markdown_report(report: dict[str, Any]) -> str:
    summary = report["summary"]
    lines = [
        "# Finance Dependency and Optionality Audit",
        "",
        "> Derived from the repository source graph. Review candidates are not automatic defects.",
        "",
        f"- Finance-touching edges: **{summary['financeEdgeCount']}**",
        f"- Cross-owner edges: **{summary['crossOwnerEdgeCount']}**",
        f"- Project/Commerce to Finance optionality candidates: **{summary['optionalityCandidateCount']}**",
        f"- Unresolved Finance edges: **{summary['unresolvedFinanceEdgeCount']}**",
        f"- Package dependency cycles: **{summary['packageCycleCount']}**",
        "",
        "## Project / Commerce optionality candidates",
        "",
    ]
    for edge in report["optionalityCandidates"]:
        lines.append(
            f"- `{edge['sourcePath']}:{edge.get('line', '?')}` "
            f"({edge['sourceOwner']}) -> `{edge['uri']}` "
            f"({edge['targetOwner']}); {edge['reason']}"
        )
    if not report["optionalityCandidates"]:
        lines.append("- None detected by the literal scanner; this is not proof of no dynamic integration.")
    lines.extend(["", "## Unresolved Finance-touching edges", ""])
    for edge in report["unresolvedFinanceEdges"]:
        lines.append(
            f"- `{edge.get('sourcePath') or edge['from']}:{edge.get('line', '?')}` "
            f"-> `{edge['uri']}` ({edge['status']})"
        )
    if not report["unresolvedFinanceEdges"]:
        lines.append("- None detected.")
    lines.extend(["", "## Package dependency cycles", ""])
    for cycle in report["packageDependencyCycles"]:
        lines.append("- " + " -> ".join(f"`{item}`" for item in cycle))
    if not report["packageDependencyCycles"]:
        lines.append("- None detected.")
    lines.extend(["", "## Ownership edge counts", "", "### By source owner", ""])
    for owner, count in report["countsBySourceOwner"].items():
        lines.append(f"- `{owner}`: {count}")
    lines.extend(["", "### By target owner", ""])
    for owner, count in report["countsByTargetOwner"].items():
        lines.append(f"- `{owner}`: {count}")
    lines.extend(["", "## Limitations", ""] + [f"- {item}" for item in report["limitations"]])
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--json-output", type=Path, required=True)
    parser.add_argument("--markdown-output", type=Path, required=True)
    args = parser.parse_args()
    graph = json.loads(args.input.read_text(encoding="utf-8"))
    result = audit(graph)
    args.json_output.parent.mkdir(parents=True, exist_ok=True)
    args.markdown_output.parent.mkdir(parents=True, exist_ok=True)
    args.json_output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    args.markdown_output.write_text(markdown_report(result), encoding="utf-8")
    print("Finance dependency audit: " + json.dumps(result["summary"], sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
