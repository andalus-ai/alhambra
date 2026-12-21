#!/usr/bin/env python3
"""Enforce Alhambra documentation ownership and changed-Markdown link integrity."""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import unicodedata
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
ROOT_AGENTS_MAX_LINES = 140
MARKDOWN_LINK = re.compile(r"!?(?:\[[^\]]*\])\((?:<([^>]+)>|([^\s)]+))(?:\s+[^)]*)?\)")
REFERENCE_LINK = re.compile(r"^\s*\[[^\]]+\]:\s*(\S+)", re.MULTILINE)
HEADING = re.compile(r"^#{1,6}\s+(.+?)\s*#*\s*$", re.MULTILINE)


def git(*args: str) -> str:
    result = subprocess.run(
        ["git", *args], cwd=ROOT, text=True, capture_output=True, check=False
    )
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"git {' '.join(args)} failed")
    return result.stdout


def changed_paths(base_ref: str, head_ref: str) -> tuple[list[str], list[str]]:
    merge_base = git("merge-base", base_ref, head_ref).strip()
    names = git("diff", "--name-status", "--find-renames", merge_base, head_ref).splitlines()
    changed: list[str] = []
    added: list[str] = []
    for row in names:
        fields = row.split("\t")
        if not fields:
            continue
        status = fields[0]
        path = fields[-1]
        if path.lower().endswith((".md", ".mdx")):
            changed.append(path)
        if status == "A" and path.lower().endswith((".md", ".mdx")):
            added.append(path)
    return changed, added


def slugify(heading: str) -> str:
    heading = re.sub(r"`([^\`]*)`", r"\1", heading)
    heading = re.sub(r"<[^>]+>", "", heading)
    heading = unicodedata.normalize("NFKD", heading).encode("ascii", "ignore").decode()
    heading = heading.lower()
    heading = re.sub(r"[^a-z0-9 _-]", "", heading)
    return re.sub(r"[\s]+", "-", heading).strip("-")


def heading_anchors(content: str) -> set[str]:
    anchors: set[str] = set()
    counts: dict[str, int] = {}
    for heading in HEADING.findall(content):
        base = slugify(heading)
        count = counts.get(base, 0)
        counts[base] = count + 1
        anchors.add(base if count == 0 else f"{base}-{count}")
    return anchors


def strip_code_blocks(content: str) -> str:
    lines = content.splitlines()
    kept: list[str] = []
    fence: str | None = None
    for line in lines:
        match = re.match(r"^\s*(`{3,}|~{3,})", line)
        if match:
            marker = match.group(1)
            if fence is None:
                fence = marker[0]
            elif marker[0] == fence:
                fence = None
            continue
        if fence is None:
            kept.append(line)
    return "\n".join(kept)


def check_link(source: Path, raw_target: str) -> str | None:
    target = raw_target.strip()
    if not target or target.startswith("#"):
        if target.startswith("#"):
            fragment = unquote(target[1:])
            if fragment and fragment not in heading_anchors(source.read_text(encoding="utf-8")):
                return f"{source.relative_to(ROOT)}: missing anchor #{fragment}"
        return None
    parsed = urlsplit(target)
    if parsed.scheme or parsed.netloc:
        return None
    path_part = unquote(parsed.path)
    fragment = unquote(parsed.fragment)
    destination = (ROOT / path_part.lstrip("/")).resolve() if path_part.startswith("/") else ((source.parent / path_part).resolve() if path_part else source.resolve())
    if not destination.exists():
        return f"{source.relative_to(ROOT)}: broken link '{target}'"
    if fragment and destination.is_file() and destination.suffix.lower() in (".md", ".mdx"):
        anchors = heading_anchors(destination.read_text(encoding="utf-8"))
        if fragment not in anchors:
            return f"{source.relative_to(ROOT)}: missing anchor '{fragment}' in '{path_part}'"
    return None


def check_markdown_links(paths: list[str]) -> list[str]:
    errors: list[str] = []
    for relative in paths:
        source = ROOT / relative
        if not source.is_file():
            continue
        content = strip_code_blocks(source.read_text(encoding="utf-8"))
        targets = [match.group(1) or match.group(2) for match in MARKDOWN_LINK.finditer(content)]
        targets.extend(REFERENCE_LINK.findall(content))
        for target in targets:
            error = check_link(source, target)
            if error:
                errors.append(error)
    return errors


def check_document_ownership(added_paths: list[str]) -> list[str]:
    errors: list[str] = []
    allowed_root_docs = {"README.md", "AGENTS.md", "CONTRIBUTING.md", "CHANGELOG.md", "Docs/README.md", "Docs/DOCUMENTATION_STRUCTURE.md", "modules/README.md"}
    allowed_prefixes = (
        "Docs/agent-guidance/",
        "Docs/architecture/",
        "Docs/capabilities/",
        "Docs/operations/",
        "Docs/migrations/",
    )
    for path in added_paths:
        if path in allowed_root_docs or path.startswith(allowed_prefixes):
            continue
        parts = Path(path).parts
        if len(parts) == 3 and parts[0] == "packages" and parts[2] in ("README.md", "AGENTS.md"):
            continue
        if len(parts) == 3 and parts[0] == "modules" and parts[2] in ("README.md", "AGENTS.md"):
            continue
        if len(parts) == 3 and parts[0] == "examples" and parts[2] in ("README.md", "AGENTS.md"):
            continue
        errors.append(
            f"{path}: new documentation must live beside its owner or under "
            "Docs/agent-guidance, Docs/architecture, Docs/capabilities, "
            "Docs/operations or Docs/migrations"
        )
    return errors



def newly_added_owner_directories(base_ref: str, head_ref: str) -> list[str]:
    """Find newly introduced package/module/example roots that need an owner README."""
    added = git("diff", "--name-only", "--diff-filter=A", base_ref, head_ref).splitlines()
    owners: set[str] = set()
    for relative in added:
        parts = Path(relative).parts
        if len(parts) < 2 or parts[0] not in ("packages", "modules", "examples"):
            continue
        owner = "/".join(parts[:2])
        if not git("ls-tree", "--name-only", base_ref, owner).strip():
            owners.add(owner)
    return sorted(owners)


def check_owner_readmes(owner_directories: list[str]) -> list[str]:
    errors: list[str] = []
    for owner in owner_directories:
        readme = ROOT / owner / "README.md"
        if not readme.is_file():
            errors.append(
                f"{owner}: new package/module/example must include a README.md "
                "describing ownership, adoption and validation"
            )
    return errors

def check_root_agents() -> list[str]:
    path = ROOT / "AGENTS.md"
    if not path.is_file():
        return ["AGENTS.md: required repository policy index is missing"]
    lines = path.read_text(encoding="utf-8").splitlines()
    if len(lines) > ROOT_AGENTS_MAX_LINES:
        return [
            f"AGENTS.md: {len(lines)} lines exceeds the {ROOT_AGENTS_MAX_LINES}-line "
            "entry-point budget; move detailed guidance to Docs/agent-guidance/"
        ]
    return []


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-ref", help="Git ref to compare against (for example origin/main)")
    parser.add_argument("--head-ref", default="HEAD", help="Head Git ref (default: HEAD)")
    parser.add_argument("--all-markdown", action="store_true", help="Check every tracked Markdown file")
    args = parser.parse_args()

    errors = check_root_agents()
    try:
        if args.all_markdown:
            paths = [
                path for path in git("ls-files", "*.md", "*.mdx").splitlines()
                if path and (ROOT / path).is_file()
            ]
            added: list[str] = []
        elif args.base_ref:
            paths, added = changed_paths(args.base_ref, args.head_ref)
            errors.extend(check_document_ownership(added))\n            errors.extend(check_owner_readmes(newly_added_owner_directories(args.base_ref, args.head_ref)))
        else:
            paths, added = [], []

        errors.extend(check_markdown_links(paths))
    except (RuntimeError, OSError, UnicodeError) as error:
        print(f"documentation governance: {error}", file=sys.stderr)
        return 2

    if errors:
        print("Documentation governance failed:")
        for error in errors:
            print(f" - {error}")
        return 1
    print(
        f"Documentation governance passed: root AGENTS.md <= "
        f"{ROOT_AGENTS_MAX_LINES} lines; checked {len(paths)} changed Markdown files."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
