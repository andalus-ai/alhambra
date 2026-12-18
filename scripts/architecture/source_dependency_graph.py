#!/usr/bin/env python3
"""Build a deterministic, evidence-oriented dependency graph for Dart source trees.

This lightweight scanner records literal import/export/part URIs and registration
markers. It is not a Dart parser; dynamic behavior requires manual review.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import re
from collections import defaultdict
from pathlib import Path
from typing import Any
import yaml

EXCLUDED_DIRS = {".git", ".dart_tool", ".idea", "build", ".flutter-plugins"}
DIRECTIVE_RE = re.compile(r"^[ \t]*(part\s+of|import|export|part)[ \t]+(.*?);", re.MULTILINE | re.DOTALL)
URI_RE = re.compile(r"""['"]([^'"]+)['"]""")
REGISTRATION_PATTERNS = {
    "routes": re.compile(r"\b(?:GoRouter|GoRoute|ShellRoute|StatefulShellRoute|RouteBase|AutoRoute|RouterConfig|onGenerateRoute|onGenerateInitialRoutes|routes\s*:)"),
    "providers": re.compile(r"\b(?:ProviderScope|ProviderContainer|ChangeNotifierProvider|StateNotifierProvider|NotifierProvider|FutureProvider|StreamProvider|Provider\.family|overrideWith(?:Value|Provider)?|registerProvider|@riverpod)\b"),
    "persistence": re.compile(r"\b(?:toJson|fromJson|jsonEncode|jsonDecode|JsonSerializable|JsonKey|TypeAdapter|HiveType|HiveField|Hive\.box|Hive\.openBox|SharedPreferencesAsync|SharedPreferencesWithCache|SharedPreferences|FlutterSecureStorage|SecureStorage|openDatabase|sqflite|DriftDatabase|DriftAccessor|MigrationStrategy|schemaVersion|IsarCollection|Isar\.open|ObjectBox|writeAsString|readAsString|writeAsBytes|readAsBytes|File\(|Directory\(|Database\.open|onUpgrade|onCreate|Migration)\b"),
}

def is_excluded(path: Path) -> bool:
    return any(part in EXCLUDED_DIRS for part in path.parts)

def discover_manifests(root: Path) -> list[Path]:
    return sorted(p for p in root.rglob("pubspec.yaml") if not is_excluded(p.relative_to(root)))

def load_packages(root: Path) -> tuple[dict[str, dict[str, Any]], list[str]]:
    packages, errors = {}, []
    for manifest_path in discover_manifests(root):
        relative = manifest_path.relative_to(root).as_posix()
        try:
            data = yaml.safe_load(manifest_path.read_text(encoding="utf-8"))
        except (OSError, yaml.YAMLError) as exc:
            errors.append(f"{relative}: cannot read manifest: {exc}")
            continue
        if not isinstance(data, dict) or not isinstance(data.get("name"), str) or not data["name"].strip():
            errors.append(f"{relative}: missing non-empty package name")
            continue
        name = data["name"].strip()
        if name in packages:
            errors.append(f"{relative}: duplicate package name {name!r} (also {packages[name]['manifest']})")
            continue
        dependency_sections = {}
        for section in ("dependencies", "dev_dependencies", "dependency_overrides"):
            values = data.get(section, {}) or {}
            dependency_sections[section] = values if isinstance(values, dict) else {}
        packages[name] = {
            "name": name, "manifest": relative,
            "directory": manifest_path.parent.relative_to(root).as_posix(),
            "dependency_sections": dependency_sections,
        }
    return packages, errors

def owner_for(path: Path, root: Path, manifests: list[Path], packages_by_manifest: dict[str, str]) -> str:
    for manifest in sorted((p for p in manifests if p.relative_to(root).as_posix() in packages_by_manifest), key=lambda p: len(p.parts), reverse=True):
        try:
            path.relative_to(manifest.parent)
            return "package:" + packages_by_manifest[manifest.relative_to(root).as_posix()]
        except ValueError:
            pass
    relative = path.relative_to(root)
    if len(relative.parts) >= 2 and relative.parts[0] == "modules":
        return "legacy-module:" + relative.parts[1]
    return "host:" + relative.parts[0] if relative.parts else "repository"


def mask_dart_comments(source: str) -> str:
    """Replace Dart comments with spaces while preserving strings and line numbers.

    Nested block comments are supported. Keeping the source length unchanged
    preserves directive offsets and original line numbers for the URI scanner.
    """
    chars = list(source)
    cursor = 0
    while cursor < len(source):
        if source.startswith("//", cursor):
            end = source.find(chr(10), cursor + 2)
            if end < 0:
                end = len(source)
            for index in range(cursor, end):
                if chars[index] != chr(13):
                    chars[index] = " "
            cursor = end
            continue
        if source.startswith("/*", cursor):
            start = cursor
            depth = 1
            cursor += 2
            while cursor < len(source) and depth:
                if source.startswith("/*", cursor):
                    depth += 1
                    cursor += 2
                elif source.startswith("*/", cursor):
                    depth -= 1
                    cursor += 2
                else:
                    cursor += 1
            for index in range(start, cursor):
                if chars[index] not in (chr(13), chr(10)):
                    chars[index] = " "
            continue

        # Skip quoted strings so comment markers inside a string are not
        # interpreted as comments. Raw and triple-quoted strings are covered.
        raw_prefix = (
            source[cursor] in "rR"
            and cursor + 1 < len(source)
            and source[cursor + 1] in ("'", '"')
            and (cursor == 0 or not (source[cursor - 1].isalnum() or source[cursor - 1] in "_$"))
        )
        quote_index = cursor + 1 if raw_prefix else cursor
        if source[quote_index] in ("'", '"'):
            quote = source[quote_index]
            triple = source.startswith(quote * 3, quote_index)
            delimiter = quote * (3 if triple else 1)
            cursor = quote_index + len(delimiter)
            while cursor < len(source):
                if source.startswith(delimiter, cursor):
                    cursor += len(delimiter)
                    break
                if not raw_prefix and source[cursor] == chr(92):
                    cursor += 2
                else:
                    cursor += 1
            continue
        cursor += 1
    return "".join(chars)


def scan(root: Path) -> dict[str, Any]:
    root = root.resolve()
    packages, errors = load_packages(root)
    manifests = discover_manifests(root)
    packages_by_manifest = {v["manifest"]: name for name, v in packages.items()}
    package_dirs = {name: root / item["directory"] for name, item in packages.items()}
    package_libs = {name: directory / "lib" for name, directory in package_dirs.items()}
    files = sorted(p for p in root.rglob("*.dart") if p.is_file() and not is_excluded(p.relative_to(root)))
    edges = []
    package_by_manifest = {item["manifest"]: name for name, item in packages.items()}
    for name, item in sorted(packages.items()):
        manifest_dir = (root / item["manifest"]).parent
        for section, dependencies in item["dependency_sections"].items():
            for dependency, spec in sorted(dependencies.items()):
                target_id = "external-package:" + dependency
                status = "resolved"
                if isinstance(spec, dict) and isinstance(spec.get("path"), str):
                    target_manifest = (manifest_dir / spec["path"] / "pubspec.yaml").resolve()
                    try:
                        target_relative = target_manifest.relative_to(root).as_posix()
                    except ValueError:
                        target_id, status = "unresolved:" + str(spec["path"]), "escapes-repository"
                    else:
                        target_name = package_by_manifest.get(target_relative)
                        if target_name:
                            target_id = "package:" + target_name
                        else:
                            target_id, status = "unresolved:" + target_relative, "path-dependency-not-found"
                edges.append({
                    "from": "package:" + name, "to": target_id,
                    "directive": "pubspec_" + section, "uri": dependency, "status": status,
                })
    nodes, registrations = [], []
    digest_paths: dict[str, list[str]] = defaultdict(list)
    known_sources = {p.resolve() for p in files}

    for source in files:
        relative = source.relative_to(root).as_posix()
        owner = owner_for(source, root, manifests, packages_by_manifest)
        try:
            content = source.read_text(encoding="utf-8")
        except (OSError, UnicodeError) as exc:
            errors.append(f"{relative}: cannot read source: {exc}")
            continue
        source_id = "file:" + relative
        digest_paths[hashlib.sha256(content.encode("utf-8")).hexdigest()].append(relative)
        nodes.append({"id": source_id, "kind": "dart-source", "path": relative, "owner": owner})
        found = {category: sorted(set(pattern.findall(content))) for category, pattern in REGISTRATION_PATTERNS.items()}
        occurrences = [
            {
                "category": category,
                "marker": match.group(0).strip(),
                "line": content.count("\n", 0, match.start()) + 1,
            }
            for category, pattern in REGISTRATION_PATTERNS.items()
            for match in pattern.finditer(content)
        ]
        if any(found.values()):
            registrations.append({
                "path": relative, "owner": owner, **found,
                "occurrences": sorted(occurrences, key=lambda item: (item["line"], item["category"], item["marker"])),
            })

        for match in DIRECTIVE_RE.finditer(mask_dart_comments(content)):
            directive, declaration = match.groups()
            for uri in URI_RE.findall(declaration):
                status, target_id = "resolved", ""
                if uri.startswith("dart:"):
                    target_id = "sdk:dart"
                elif uri.startswith("package:flutter/"):
                    target_id = "external-package:flutter"
                elif uri.startswith("package:"):
                    remainder = uri[len("package:"):]
                    package_name, _, suffix = remainder.partition("/")
                    if package_name in packages:
                        # Dart permits both package:name.dart and package:name/path.dart.
                        # Resolve the package-root form to the conventional lib/name.dart
                        # entry point instead of incorrectly reporting it as unresolved.
                        relative_target = suffix or (package_name + ".dart")
                        candidate = (package_libs[package_name] / relative_target).resolve()
                        if candidate in known_sources:
                            target_id = "file:" + candidate.relative_to(root).as_posix()
                        else:
                            target_id = "package:" + package_name
                            status = "package-file-not-found"
                    else:
                        target_id = "external-package:" + package_name
                else:
                    candidate = (source.parent / uri.split("?", 1)[0].split("#", 1)[0]).resolve()
                    try:
                        candidate.relative_to(root)
                    except ValueError:
                        target_id, status = "unresolved:" + uri, "escapes-repository"
                    else:
                        if candidate in known_sources:
                            target_id = "file:" + candidate.relative_to(root).as_posix()
                        else:
                            target_id, status = "unresolved:" + candidate.relative_to(root).as_posix(), "local-file-not-found"
                edges.append({
                    "from": source_id, "to": target_id,
                    "directive": directive.replace(" ", "_"), "uri": uri,
                    "line": content.count("\n", 0, match.start()) + 1,
                    "status": status,
                })

    for name, item in sorted(packages.items()):
        nodes.append({"id": "package:" + name, "kind": "dart-package", "name": name, "manifest": item["manifest"], "directory": item["directory"]})
    duplicates = [{"sha256": digest, "paths": sorted(paths)} for digest, paths in sorted(digest_paths.items()) if len(paths) > 1]
    nodes.sort(key=lambda item: item["id"])
    # Manifest dependency edges have no source line; sort them before source edges.
    edges.sort(key=lambda item: (item["from"], item.get("line", 0), item["directive"], item["uri"], item["to"]))
    registrations.sort(key=lambda item: item["path"])
    return {
        "schemaVersion": 1,
        "scanner": "scripts/architecture/source_dependency_graph.py",
        "scannerMode": "literal-uri-regex; manual-review-required",
        "root": ".",
        "summary": {
            "packageCount": len(packages), "dartFileCount": len(files), "edgeCount": len(edges),
            "registrationFileCount": len(registrations), "exactDuplicateGroupCount": len(duplicates),
            "unresolvedEdgeCount": sum(1 for edge in edges if edge["status"] != "resolved"),
        },
        "packages": [packages[name] for name in sorted(packages)],
        "nodes": nodes, "edges": edges, "registrations": registrations,
        "exactDuplicateCandidates": duplicates, "errors": sorted(errors),
    }

def markdown_report(graph: dict[str, Any]) -> str:
    summary = graph["summary"]
    lines = [
        "# Dart Source Dependency Graph", "",
        "> Generated by a lightweight literal-URI scanner. This is evidence for review,",
        "> not a complete Dart AST or proof of runtime reachability.", "",
        f"- Scanner mode: **{graph['scannerMode']}**",
        f"- Packages: **{summary['packageCount']}**",
        f"- Dart files: **{summary['dartFileCount']}**",
        f"- Import/export/part edges: **{summary['edgeCount']}**",
        f"- Files with route/provider/persistence markers: **{summary['registrationFileCount']}**",
        f"- Exact-content duplicate groups: **{summary['exactDuplicateGroupCount']}**",
        f"- Non-resolved edges: **{summary['unresolvedEdgeCount']}**", "",
        f"- Scanner review mode: **{graph['scannerMode']}**", "",
        "## Review requirements", "",
        "- Resolve local-file-not-found, escapes-repository and package-file-not-found edges.",
        "- Inspect conditional imports, generated sources, reflection, string-based route names,",
        "  dynamic provider registration, persisted keys and storage lifecycle manually.",
        "- Persistence markers are lexical candidates; they do not prove an active store, complete schema inventory or migration coverage.",
        "- Exact-content groups are candidates only; they do not establish semantic equivalence.",
        "- Registration markers are lexical hints, not a complete registry or call graph.", "",
        "## Route/provider registration candidates", "",
    ]
    route_provider_items = [
        item for item in graph["registrations"]
        if item["routes"] or item["providers"]
    ]
    for item in route_provider_items:
        markers = []
        if item["routes"]:
            markers.append("routes: " + ", ".join(item["routes"]))
        if item["providers"]:
            markers.append("providers: " + ", ".join(item["providers"]))
        if item.get("persistence"):
            markers.append("persistence: " + ", ".join(item["persistence"]))
        lines.append(f"- {item['path']} ({item['owner']}): " + "; ".join(markers))
    if not route_provider_items:
        lines.append("- None detected.")
    lines.extend(["", "## Persistence and serialization candidates", ""])
    for item in graph["registrations"]:
        if item.get("persistence"):
            lines.append(f"- {item['path']} ({item['owner']}): " + ", ".join(item["persistence"]))
    if not any(item.get("persistence") for item in graph["registrations"]):
        lines.append("- None detected.")
    lines.extend(["", "## Exact-content duplicate candidates", ""])
    for group in graph["exactDuplicateCandidates"]:
        lines.append("- SHA-256 " + group["sha256"][:12] + ": " + ", ".join(group["paths"]))
    if not graph["exactDuplicateCandidates"]:
        lines.append("- None detected.")
    if graph["errors"]:
        lines.extend(["", "## Scanner errors", ""] + [f"- {error}" for error in graph["errors"]])
    return "\n".join(lines) + "\n"

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json-output", type=Path)
    parser.add_argument("--markdown-output", type=Path)
    args = parser.parse_args()
    graph = scan(args.root)
    if args.json_output:
        args.json_output.parent.mkdir(parents=True, exist_ok=True)
        args.json_output.write_text(json.dumps(graph, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.markdown_output:
        args.markdown_output.parent.mkdir(parents=True, exist_ok=True)
        args.markdown_output.write_text(markdown_report(graph), encoding="utf-8")
    print("Dart source graph: " + json.dumps(graph["summary"], sort_keys=True))
    for error in graph["errors"]:
        print("ERROR: " + error)
    return 1 if graph["errors"] else 0

if __name__ == "__main__":
    raise SystemExit(main())
