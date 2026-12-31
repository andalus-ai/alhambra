#!/usr/bin/env python3
"""Inventory lexical references to Alhambra's generic Dart Cache APIs.

This is a source census, not a Dart AST, type checker, or runtime call graph.
Generated Dart and build/tool directories are excluded; dynamic behavior needs review.
"""
from __future__ import annotations
import argparse
import json
import re
from pathlib import Path
from typing import Any

from source_dependency_graph import mask_dart_comments

EXCLUDED_DIRS = {".git", ".dart_tool", ".idea", "build", ".flutter-plugins"}
GENERATED_SUFFIXES = (".g.dart", ".freezed.dart")
SYMBOLS = ("Cache", "PartitionedCache", "CacheNamespace", "CacheKeyScope", "MemoryCache", "Sqlite3Cache", "NumouTenantCacheLifecycle")
SYMBOL_RE = {name: re.compile(r"\b" + re.escape(name) + r"\b") for name in SYMBOLS}
IMPORT_RE = re.compile(r"""^[ \t]*(?:import|export)[ \t]+['"]([^'"]+)['"]""", re.MULTILINE)
CACHE_PACKAGE_URI = "package:alhambra_data/alhambra_data.dart"

def excluded(path: Path) -> bool:
    return any(part in EXCLUDED_DIRS for part in path.parts) or path.name.endswith(GENERATED_SUFFIXES)

def owner(path: Path, root: Path) -> str:
    parts = path.relative_to(root).parts
    if len(parts) >= 2 and parts[0] == "packages":
        return "package:" + parts[1]
    if len(parts) >= 2 and parts[0] == "modules":
        return "legacy-module:" + parts[1]
    return "host:" + parts[0] if parts else "repository"


def mask_dart_strings(source: str) -> str:
    """Mask Dart string literals while preserving offsets and line numbers.

    Import URIs are extracted before this function is used. Interpolated
    expressions are masked too: this remains a conservative lexical scan,
    not an AST or type checker.
    """
    chars = list(source)
    cursor = 0
    while cursor < len(source):
        raw_prefix = (
            source[cursor] in "rR"
            and cursor + 1 < len(source)
            and source[cursor + 1] in ("'", '"')
            and (cursor == 0 or not (source[cursor - 1].isalnum() or source[cursor - 1] in "_$"))
        )
        quote_index = cursor + 1 if raw_prefix else cursor
        if source[quote_index] not in ("'", '"'):
            cursor += 1
            continue
        quote = source[quote_index]
        triple = source.startswith(quote * 3, quote_index)
        delimiter = quote * (3 if triple else 1)
        start = cursor
        cursor = quote_index + len(delimiter)
        while cursor < len(source):
            if source.startswith(delimiter, cursor):
                cursor += len(delimiter)
                break
            if not raw_prefix and source[cursor] == chr(92):
                cursor += 2
            else:
                cursor += 1
        for index in range(start, min(cursor, len(source))):
            if chars[index] not in (chr(13), chr(10)):
                chars[index] = " "
    return "".join(chars)

def scan(root: Path) -> dict[str, Any]:
    root = root.resolve()
    records, errors = [], []
    dart_files = sorted(p for p in root.rglob("*.dart") if p.is_file() and not excluded(p.relative_to(root)))
    for path in dart_files:
        relative = path.relative_to(root).as_posix()
        try:
            source = path.read_text(encoding="utf-8")
        except (OSError, UnicodeError) as exc:
            errors.append(f"{relative}: {exc}")
            continue
        code = mask_dart_comments(source)
        imports = IMPORT_RE.findall(code)
        code_only = mask_dart_strings(code)
        hits = {name: [code_only.count("\n", 0, m.start()) + 1 for m in pattern.finditer(code_only)] for name, pattern in SYMBOL_RE.items()}
        hits = {name: lines for name, lines in hits.items() if lines}
        cache_imports = sorted(uri for uri in imports if uri == CACHE_PACKAGE_URI or uri.startswith("package:alhambra_data/src/cache/"))
        if not hits and not cache_imports:
            continue
        evidence_class = "symbol-reference" if hits else "import-only"
        source_kind = (
            "test" if "test" in path.relative_to(root).parts or path.name.endswith("_test.dart")
            else "cache-core" if relative.startswith("packages/alhambra_data/lib/src/cache/")
            else "host-or-module" if relative.startswith(("alhambra_app/", "modules/", "examples/"))
            else "package-source"
        )
        records.append({
            "path": relative,
            "evidenceClass": evidence_class,
            "sourceKind": source_kind,
            "owner": owner(path, root),
            "importsCachePackage": CACHE_PACKAGE_URI in imports,
            "cacheImports": cache_imports,
            "symbols": hits,
            "possibleClearCalls": [code.count("\n", 0, m.start()) + 1 for m in re.finditer(r"\.clear\s*\(", code_only)],
        })
    records.sort(key=lambda item: item["path"])
    owner_counts: dict[str, int] = {}
    for item in records:
        owner_counts[item["owner"]] = owner_counts.get(item["owner"], 0) + 1
    return {
        "schemaVersion": 2,
        "scanner": "scripts/architecture/cache_consumer_inventory.py",
        "scannerMode": "lexical-symbol-and-import-census; manual-review-required",
        "exclusions": {"directories": sorted(EXCLUDED_DIRS), "generatedSuffixes": list(GENERATED_SUFFIXES)},
        "summary": {
            "dartFileCount": len(dart_files),
            "candidateFileCount": len(records),
            "cachePackageImportCount": sum(1 for item in records if item["importsCachePackage"]),
            "symbolReferenceFileCount": sum(1 for item in records if item["evidenceClass"] == "symbol-reference"),
            "importOnlyFileCount": sum(1 for item in records if item["evidenceClass"] == "import-only"),
            "hostOrModuleSymbolReferenceCount": sum(1 for item in records if item["sourceKind"] == "host-or-module" and item["evidenceClass"] == "symbol-reference"),
            "hostOrModuleImportOnlyCount": sum(1 for item in records if item["sourceKind"] == "host-or-module" and item["evidenceClass"] == "import-only"),
            "symbolOccurrenceCount": sum(sum(len(rows) for rows in item["symbols"].values()) for item in records),
            "possibleClearCallCount": sum(len(item["possibleClearCalls"]) for item in records),
            "errorCount": len(errors),
        },
        "ownerCounts": dict(sorted(owner_counts.items())),
        "candidates": records,
        "errors": sorted(errors),
    }

def markdown_report(result: dict[str, Any]) -> str:
    summary = result["summary"]
    lines = [
        "# Generic Cache Consumer Inventory", "",
        "> Generated by a lexical Dart source scanner. This is not a Dart AST,",
        "> type checker, complete call graph, proof of runtime reachability, or",
        "> proof that every .clear() call targets a Cache instance.", "",
        f"- Scanner mode: **{result['scannerMode']}**",
        f"- Authored Dart files scanned: **{summary['dartFileCount']}**",
        f"- Candidate files: **{summary['candidateFileCount']}**",
        f"- Files importing the public alhambra_data library: **{summary['cachePackageImportCount']}**",
        f"- Files with generic cache symbol references: **{summary['symbolReferenceFileCount']}**",
        f"- Import-only candidate files (not evidence of Cache use): **{summary['importOnlyFileCount']}**",
        f"- Host/module symbol-reference candidates (manual review required): **{summary['hostOrModuleSymbolReferenceCount']}**",
        f"- Host/module import-only candidates: **{summary['hostOrModuleImportOnlyCount']}**",
        f"- Generic cache symbol occurrences: **{summary['symbolOccurrenceCount']}**",
        f"- Possible .clear() calls in candidate files: **{summary['possibleClearCallCount']}**",
        f"- Read errors: **{summary['errorCount']}**", "", "## Ownership summary", "",
    ]
    for key, count in result["ownerCounts"].items():
        lines.append(f"- {key}: {count} candidate file(s)")
    lines.extend(["", "## Candidate files", ""])
    for item in result["candidates"]:
        symbols = ", ".join(f"{name} (lines {', '.join(map(str, rows))})" for name, rows in item["symbols"].items()) or "public cache import only"
        imports = ", ".join(item["cacheImports"]) or "no direct cache import detected"
        clears = ", ".join(map(str, item["possibleClearCalls"])) or "none detected"
        lines.extend([f"- {item['path']} ({item['owner']})", f"  - evidence: {item['evidenceClass']} / {item['sourceKind']}", f"  - imports: {imports}", f"  - symbols: {symbols}", f"  - possible clear calls: {clears}"])
    if not result["candidates"]:
        lines.append("- None detected.")
    lines.extend([
        "", "## Review requirements", "",
        "- Inspect imports, aliases, re-exports, constructor injection and concrete runtime registrations.",
        "- Trace every read/write/remove/clear call, including background jobs and tests.",
        "- Treat possible .clear() calls as lexical hints only; confirm the receiver's static type.",
        "- Identifiers inside string literals are excluded; interpolated expressions are not parsed.",
        "- Inspect conditional imports, generated-code consumers, reflection and dynamic registrations separately.",
        "- Classify each store by trusted owner: global, device, demo-profile, principal, project, tenant or capability.",
        "- Do not migrate a consumer or add a broad lint from this report alone.",
    ])
    if result["errors"]:
        lines.extend(["", "## Read errors", ""] + [f"- {error}" for error in result["errors"]])
    return "\n".join(lines) + "\n"

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json-output", type=Path)
    parser.add_argument("--markdown-output", type=Path)
    args = parser.parse_args()
    result = scan(args.root)
    if args.json_output:
        args.json_output.parent.mkdir(parents=True, exist_ok=True)
        args.json_output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.markdown_output:
        args.markdown_output.parent.mkdir(parents=True, exist_ok=True)
        args.markdown_output.write_text(markdown_report(result), encoding="utf-8")
    print("Cache consumer inventory: " + json.dumps(result["summary"], sort_keys=True))
    for error in result["errors"]:
        print("ERROR: " + error)
    return 1 if result["errors"] else 0

if __name__ == "__main__":
    raise SystemExit(main())
