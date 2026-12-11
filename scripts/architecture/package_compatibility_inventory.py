#!/usr/bin/env python3
"""Generate a declared Dart/Flutter compatibility inventory from pubspec manifests."""

from __future__ import annotations
import argparse
import json
from pathlib import Path
from typing import Any
import yaml

EXCLUDED_DIRS = {".git", ".dart_tool", "build"}

def discover_manifests(root: Path) -> list[Path]:
    return sorted(path for path in root.rglob("pubspec.yaml")
                  if not any(part in EXCLUDED_DIRS for part in path.relative_to(root).parts))

def package_kind(relative: Path) -> str:
    if relative.parts[0] == "packages":
        return "library"
    if relative.parts[0] == "examples":
        return "example"
    if relative.parts[0] == "alhambra":
        return "application-host"
    return "other"

def load_inventory(root: Path) -> dict[str, Any]:
    packages: list[dict[str, Any]] = []
    errors: list[str] = []
    seen: dict[str, str] = {}
    manifests = discover_manifests(root)
    for path in manifests:
        relative = path.relative_to(root).as_posix()
        try:
            manifest = yaml.safe_load(path.read_text(encoding="utf-8"))
        except (OSError, yaml.YAMLError) as exc:
            errors.append(f"{relative}: cannot parse manifest: {exc}")
            continue
        if not isinstance(manifest, dict):
            errors.append(f"{relative}: manifest root must be a mapping")
            continue
        name = manifest.get("name")
        if not isinstance(name, str) or not name.strip():
            errors.append(f"{relative}: missing non-empty package name")
            continue
        if name in seen:
            errors.append(f"{relative}: duplicate package name {name!r} (also {seen[name]})")
            continue
        seen[name] = relative
        environment = manifest.get("environment") or {}
        if not isinstance(environment, dict):
            environment = {}
        flutter = environment.get("flutter") or {}
        if not isinstance(flutter, dict):
            flutter = {}
        publish_to = manifest.get("publish_to")
        packages.append({
            "name": name,
            "kind": package_kind(Path(relative)),
            "manifest": relative,
            "version": str(manifest.get("version") or "not-declared"),
            "description": str(manifest.get("description") or ""),
            "publishTo": str(publish_to) if publish_to is not None else "pub.dev (Dart default)",
            "dartSdkConstraint": str(environment.get("sdk") or "not-declared"),
            "flutterSdkConstraint": str(flutter.get("sdk") or "not-declared"),
            "compatibilityEvidence": "not established by pubspec.yaml",
        })
    packages.sort(key=lambda item: item["name"])
    return {
        "schemaVersion": 1,
        "packageCount": len(packages),
        "manifestCount": len(manifests),
        "compatibilityEvidencePolicy": "Manifest constraints are declarations, not tested compatibility. CI evidence must be recorded separately.",
        "errors": errors,
        "packages": packages,
    }

def markdown_report(inventory: dict[str, Any]) -> str:
    lines = [
        "# Declared Dart and Flutter Compatibility Inventory",
        "",
        "> Generated from package manifests. Constraints are declarations, not proof that",
        "> every SDK version resolves, analyzes, builds, or passes tests.",
        "",
        f"- Packages discovered: **{inventory['packageCount']}**",
        f"- Manifests discovered: **{inventory['manifestCount']}**",
        "- Tested SDK compatibility: **not established by this inventory**",
        "",
        "| Package | Kind | Version | Dart SDK | Flutter SDK | Publication | Manifest |",
        "|---|---|---:|---|---|---|---|",
    ]
    for item in inventory["packages"]:
        values = [item["name"], item["kind"], item["version"],
                  item["dartSdkConstraint"], item["flutterSdkConstraint"],
                  item["publishTo"], item["manifest"]]
        escaped = [value.replace("|", "\\|").replace("\n", " ") for value in values]
        lines.append("| " + " | ".join(escaped) + " |")
    lines.extend([
        "",
        "## Evidence interpretation",
        "",
        "- Dart and Flutter columns reproduce constraints declared in each manifest.",
        "- A missing constraint is shown as not-declared; no constraint is inferred.",
        "- Publication metadata records publish_to or the Dart default. It is not a release-readiness assessment.",
        "- This report does not establish supported operating systems, minimum SDK resolution, analyzer success, test success, or runtime compatibility.",
        "- Add tested SDK versions only when backed by explicit CI jobs and retained run evidence.",
        "",
    ])
    if inventory["errors"]:
        lines.extend(["## Manifest errors", ""])
        lines.extend(f"- {error}" for error in inventory["errors"])
        lines.append("")
    return "\n".join(lines)

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json-output", type=Path)
    parser.add_argument("--markdown-output", type=Path)
    args = parser.parse_args()
    inventory = load_inventory(args.root.resolve())
    if args.json_output:
        args.json_output.parent.mkdir(parents=True, exist_ok=True)
        args.json_output.write_text(json.dumps(inventory, indent=2) + "\n", encoding="utf-8")
    if args.markdown_output:
        args.markdown_output.parent.mkdir(parents=True, exist_ok=True)
        args.markdown_output.write_text(markdown_report(inventory), encoding="utf-8")
    print(f"Discovered {inventory['packageCount']} packages from {inventory['manifestCount']} manifests.")
    print("SDK constraints are declared metadata; tested compatibility is not inferred.")
    for error in inventory["errors"]:
        print(f"ERROR: {error}")
    if args.json_output:
        print(f"JSON inventory: {args.json_output}")
    if args.markdown_output:
        print(f"Markdown report: {args.markdown_output}")
    return 1 if inventory["errors"] else 0

if __name__ == "__main__":
    raise SystemExit(main())
