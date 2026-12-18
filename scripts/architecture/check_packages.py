#!/usr/bin/env python3
"""Validate Alhambra's Dart package inventory and dependency boundaries."""

from __future__ import annotations
import argparse
import json
import re
import sys
from collections import defaultdict
from pathlib import Path
from typing import Any
import yaml

ROOT = Path(__file__).resolve().parents[2]
EXCLUDED_DIRS = {".git", ".dart_tool", "build"}
UI_OPTIONAL_PREFIXES = (
    "alhambra_identity", "alhambra_workspace", "alhambra_services",
    "alhambra_data", "alhambra_network", "alhambra_intelligence",
)
UI_OPTIONAL_PACKAGES = {"alhambra_plugin_runtime", "alhambra_plugin_host_services"}

def discover_manifests() -> list[Path]:
    return sorted(
        path for path in ROOT.rglob("pubspec.yaml")
        if not any(part in EXCLUDED_DIRS for part in path.relative_to(ROOT).parts)
    )

def dependency_entries(manifest: dict[str, Any]) -> dict[str, Any]:
    dependencies: dict[str, Any] = {}
    for section in ("dependencies", "dev_dependencies", "dependency_overrides"):
        values = manifest.get(section, {}) or {}
        if isinstance(values, dict):
            dependencies.update(values)
    return dependencies


PRODUCT_PACKAGE_RE = re.compile(r"^(?:wayang|andalus|cifr|iket|gamelan|aqli)(?:_|/|$)")


def _skip_string(source: str, index: int) -> int:
    quote = source[index]
    triple = source.startswith(quote * 3, index)
    delimiter = quote * (3 if triple else 1)
    cursor = index + len(delimiter)
    while cursor < len(source):
        if source[cursor] == "\\":
            cursor += 2
            continue
        if source.startswith(delimiter, cursor):
            return cursor + len(delimiter)
        if not triple and source[cursor] == "\n":
            return cursor + 1
        cursor += 1
    return cursor


def _skip_comment(source: str, index: int) -> int:
    """Skip one Dart comment, including nested block comments."""
    if source.startswith("//", index):
        newline = source.find("\n", index + 2)
        return len(source) if newline < 0 else newline + 1
    if source.startswith("/*", index):
        depth = 1
        cursor = index + 2
        while cursor < len(source) and depth:
            if source.startswith("/*", cursor):
                depth += 1
                cursor += 2
            elif source.startswith("*/", cursor):
                depth -= 1
                cursor += 2
            else:
                cursor += 1
        return cursor
    return index


def _directive_uris(declaration: str) -> list[str]:
    uris: list[str] = []
    cursor = 0
    while cursor < len(declaration):
        comment_end = _skip_comment(declaration, cursor)
        if comment_end != cursor:
            cursor = comment_end
            continue
        if declaration[cursor] in ("'", '"'):
            end = _skip_string(declaration, cursor)
            literal = declaration[cursor:end]
            quote = declaration[cursor]
            width = 3 if literal.startswith(quote * 3) else 1
            uris.append(literal[width:-width])
            cursor = end
            continue
        cursor += 1
    return uris


def _iter_directives(source: str):
    """Yield top-level Dart import/export declarations, excluding comments and strings."""
    cursor = 0
    brace_depth = 0
    while cursor < len(source):
        comment_end = _skip_comment(source, cursor)
        if comment_end != cursor:
            cursor = comment_end
            continue
        char = source[cursor]
        if char in ("'", '"'):
            cursor = _skip_string(source, cursor)
            continue
        if char == "{":
            brace_depth += 1
            cursor += 1
            continue
        if char == "}":
            brace_depth = max(0, brace_depth - 1)
            cursor += 1
            continue
        keyword = next((word for word in ("import", "export") if source.startswith(word, cursor)), None)
        if brace_depth == 0 and keyword:
            before_ok = cursor == 0 or not (source[cursor - 1].isalnum() or source[cursor - 1] in "_$")
            end_keyword = cursor + len(keyword)
            after_ok = end_keyword == len(source) or not (source[end_keyword].isalnum() or source[end_keyword] in "_$")
            if before_ok and after_ok:
                semicolon = end_keyword
                while semicolon < len(source):
                    comment_end = _skip_comment(source, semicolon)
                    if comment_end != semicolon:
                        semicolon = comment_end
                        continue
                    if source[semicolon] in ("'", '"'):
                        semicolon = _skip_string(source, semicolon)
                        continue
                    if source[semicolon] == ";":
                        break
                    semicolon += 1
                if semicolon < len(source):
                    yield keyword, source[cursor:semicolon]
                    cursor = semicolon + 1
                    continue
        cursor += 1

def validate_source_boundaries(root: Path, packages: dict[str, dict[str, Any]]) -> list[str]:
    """Check Dart imports/exports in package lib trees against declared boundaries."""
    errors: list[str] = []
    for package_name, package in sorted(packages.items()):
        package_dir = root / package["directory"]
        lib_dir = package_dir / "lib"
        if not lib_dir.is_dir():
            continue
        runtime_dependencies = package.get("runtime_dependencies", {})
        for source in sorted(lib_dir.rglob("*.dart")):
            try:
                content = source.read_text(encoding="utf-8")
            except OSError as exc:
                errors.append(f"{source.relative_to(root)}: cannot read Dart source: {exc}")
                continue
            relative_source = source.relative_to(root).as_posix()
            for directive, declaration in _iter_directives(content):
                for uri in _directive_uris(declaration):
                    if uri.startswith("dart:"):
                        continue
                    if uri.startswith("package:"):
                        target = uri[len("package:"):].split("/", 1)[0]
                        if PRODUCT_PACKAGE_RE.match(target):
                            errors.append(f"{relative_source}: {directive} imports downstream product package '{target}'")
                        if target == package_name:
                            continue
                        if target not in runtime_dependencies:
                            errors.append(f"{relative_source}: {directive} uses package '{target}' which is not a runtime dependency in pubspec.yaml")
                        continue
                    target_path = (source.parent / uri.split("?", 1)[0].split("#", 1)[0]).resolve()
                    try:
                        target_path.relative_to(lib_dir.resolve())
                    except ValueError:
                        errors.append(f"{relative_source}: {directive} relative URI '{uri}' escapes package lib/")
                        continue
                    if directive == "export" and not target_path.is_file():
                        errors.append(f"{relative_source}: exported relative file '{uri}' does not exist")
    return errors

def load_issue_baseline(path: Path) -> set[str]:
    """Load exact, repository-relative issue signatures accepted during migration."""
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or data.get("schemaVersion") != 1:
        raise ValueError("baseline must be a schemaVersion 1 object")
    values = data.get("issues")
    if not isinstance(values, list) or any(not isinstance(value, str) or not value for value in values):
        raise ValueError("baseline issues must be a list of non-empty strings")
    if len(values) != len(set(values)):
        raise ValueError("baseline contains duplicate issue signatures")
    return set(values)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json-output", type=Path, help="Write discovered package inventory as JSON.")
    parser.add_argument(
        "--baseline", type=Path,
        default=ROOT / "scripts/architecture/package_architecture_baseline.json",
        help="Exact known-issue baseline; new and stale signatures fail validation.",
    )
    parser.add_argument(
        "--strict", action="store_true",
        help="Fail on every repository issue, ignoring the migration baseline.",
    )
    args = parser.parse_args()
    errors: list[str] = []
    packages: dict[str, dict[str, Any]] = {}
    manifest_paths = discover_manifests()

    for path in manifest_paths:
        relative = path.relative_to(ROOT).as_posix()
        try:
            data = yaml.safe_load(path.read_text(encoding="utf-8"))
        except (OSError, yaml.YAMLError) as exc:
            errors.append(f"{relative}: cannot parse YAML: {exc}")
            continue
        if not isinstance(data, dict):
            errors.append(f"{relative}: manifest root must be a mapping")
            continue
        name = data.get("name")
        if not isinstance(name, str) or not name.strip():
            errors.append(f"{relative}: missing non-empty package name")
            continue
        if name in packages:
            errors.append(f"{relative}: duplicate package name '{name}' (also {packages[name]['manifest']})")
            continue
        package_dir = path.parent
        if relative.startswith("packages/") and package_dir.name != name:
            errors.append(f"{relative}: package directory '{package_dir.name}' does not match name '{name}'")
        packages[name] = {
            "name": name,
            "manifest": relative,
            "directory": package_dir.relative_to(ROOT).as_posix(),
            "sdk": (data.get("environment") or {}).get("sdk") if isinstance(data.get("environment"), dict) else None,
            "dependencies": dependency_entries(data),
            "runtime_dependencies": data.get("dependencies", {}) or {},
            "dev_dependencies": data.get("dev_dependencies", {}) or {},
        }

    graph: dict[str, set[str]] = defaultdict(set)
    for name, package in packages.items():
        manifest_path = ROOT / package["manifest"]
        for dependency, spec in package["dependencies"].items():
            if not isinstance(spec, dict) or "path" not in spec:
                continue
            target_dir = (manifest_path.parent / str(spec["path"])).resolve()
            target_manifest = target_dir / "pubspec.yaml"
            try:
                target_relative = target_manifest.relative_to(ROOT).as_posix()
            except ValueError:
                errors.append(f"{package['manifest']}: path dependency '{dependency}' escapes repository root")
                continue
            if not target_manifest.is_file():
                errors.append(f"{package['manifest']}: path dependency '{dependency}' points to missing {target_relative}")
                continue
            target = next((candidate for candidate, item in packages.items()
                           if item["manifest"] == target_relative), None)
            if target is None:
                errors.append(f"{package['manifest']}: path dependency '{dependency}' targets undiscovered package ({target_relative})")
                continue
            if dependency != target:
                errors.append(f"{package['manifest']}: path dependency key '{dependency}' resolves to package '{target}'")
            graph[name].add(target)

    visiting: set[str] = set()
    visited: set[str] = set()
    stack: list[str] = []
    reported_cycles: set[tuple[str, ...]] = set()
    def visit(node: str) -> None:
        if node in visited:
            return
        if node in visiting:
            start = stack.index(node)
            cycle = stack[start:] + [node]
            canonical = tuple(sorted(set(cycle)))
            if canonical not in reported_cycles:
                reported_cycles.add(canonical)
                errors.append("dependency cycle: " + " -> ".join(cycle))
            return
        visiting.add(node)
        stack.append(node)
        for target in sorted(graph[node]):
            visit(target)
        stack.pop()
        visiting.remove(node)
        visited.add(node)

    for package_name in sorted(packages):
        visit(package_name)

    ui = packages.get("alhambra_ui")
    if ui:
        for dependency in ui["runtime_dependencies"]:
            if dependency in UI_OPTIONAL_PACKAGES or dependency.startswith(UI_OPTIONAL_PREFIXES):
                errors.append(f"{ui['manifest']}: optional integration '{dependency}' must not be a runtime dependency")

    errors.extend(validate_source_boundaries(ROOT, packages))

    baseline_issues: set[str] = set()
    new_issues: list[str] = []
    stale_issues: list[str] = []
    baseline_error: str | None = None
    if not args.strict:
        try:
            baseline_issues = load_issue_baseline(args.baseline)
            current_issues = set(errors)
            new_issues = sorted(current_issues - baseline_issues)
            stale_issues = sorted(baseline_issues - current_issues)
        except (OSError, json.JSONDecodeError, ValueError) as exc:
            baseline_error = f"cannot load issue baseline {args.baseline}: {exc}"

    inventory = {
        "schemaVersion": 1,
        "packageCount": len(packages),
        "validation": {
            "mode": "strict" if args.strict else "baseline",
            "issueOccurrences": len(errors),
            "uniqueIssueSignatures": len(set(errors)),
            "knownIssueSignatures": len(set(errors) & baseline_issues),
            "newIssueSignatures": len(new_issues),
            "staleBaselineSignatures": len(stale_issues),
        },
        "packages": [
            {"name": item["name"], "manifest": item["manifest"], "directory": item["directory"],
             "sdk": item["sdk"], "pathDependencies": sorted(graph[item["name"]])}
            for item in sorted(packages.values(), key=lambda value: value["name"])
        ],
    }
    if args.json_output:
        args.json_output.parent.mkdir(parents=True, exist_ok=True)
        args.json_output.write_text(json.dumps(inventory, indent=2) + "\n", encoding="utf-8")
    print(f"Discovered {len(packages)} unique Dart/Flutter packages from {len(manifest_paths)} manifests.")
    if baseline_error:
        print(f"Architecture validation failed: {baseline_error}", file=sys.stderr)
        return 1
    if args.strict and errors:
        print(f"Strict architecture validation failed with {len(errors)} issue(s):", file=sys.stderr)
        for error in errors:
            print(f" - {error}", file=sys.stderr)
        return 1
    if not args.strict and (new_issues or stale_issues):
        print(
            f"Architecture baseline drift: {len(new_issues)} new and "
            f"{len(stale_issues)} stale issue signature(s).",
            file=sys.stderr,
        )
        for error in new_issues:
            print(f" NEW: {error}", file=sys.stderr)
        for error in stale_issues:
            print(f" STALE (remove from baseline): {error}", file=sys.stderr)
        return 1
    if args.strict:
        print("Strict manifest, dependency graph, source import/export, and UI boundary checks passed.")
    else:
        print(
            f"Architecture checks passed with {len(errors)} known issue occurrence(s) "
            f"across {len(set(errors))} baseline signatures; no new or stale signatures."
        )
        print("Use --strict to run the full zero-debt audit.")
    if args.json_output:
        print(f"Package inventory written to {args.json_output}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
