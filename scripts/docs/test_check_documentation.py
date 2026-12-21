"""Tests for the documentation governance checker."""

from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).with_name("check_documentation.py")
SPEC = importlib.util.spec_from_file_location("check_documentation", MODULE_PATH)
CHECKER = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(CHECKER)


class DocumentationGovernanceTests(unittest.TestCase):
    def test_slugify_matches_github_style_heading(self):
        self.assertEqual(CHECKER.slugify("Module-local `ARB` catalogs"), "module-local-arb-catalogs")

    def test_duplicate_heading_anchors_are_disambiguated(self):
        anchors = CHECKER.heading_anchors("# Overview\n\n## Overview")
        self.assertEqual(anchors, {"overview", "overview-1"})

    def test_code_blocks_are_ignored_for_link_checks(self):
        content = "A [valid](README.md) link.\n\n```md\n[not real](missing.md)\n```"
        stripped = CHECKER.strip_code_blocks(content)
        self.assertIn("[valid](README.md)", stripped)
        self.assertNotIn("missing.md", stripped)

    def test_new_docs_must_have_an_owner(self):
        errors = CHECKER.check_document_ownership([
            "Docs/NEW_GUIDE.md",
            "Docs/architecture/BOUNDARY.md",
            "packages/alhambra_core/README.md",
        ])
        self.assertEqual(len(errors), 1)
        self.assertIn("Docs/NEW_GUIDE.md", errors[0])

    def test_new_owner_requires_readme(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            (root / "packages" / "sample").mkdir(parents=True)
            original = CHECKER.ROOT
            try:
                CHECKER.ROOT = root
                errors = CHECKER.check_owner_readmes(["packages/sample"])
                self.assertEqual(len(errors), 1)
                (root / "packages" / "sample" / "README.md").write_text("# Sample", encoding="utf-8")
                self.assertEqual(CHECKER.check_owner_readmes(["packages/sample"]), [])
            finally:
                CHECKER.ROOT = original

    def test_relative_link_must_exist(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "guide.md"
            source.write_text("# Guide\n", encoding="utf-8")
            original = CHECKER.ROOT
            try:
                CHECKER.ROOT = root
                error = CHECKER.check_link(source, "missing.md")
            finally:
                CHECKER.ROOT = original
        self.assertIn("broken link", error or "")

    def test_local_anchor_must_exist(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "guide.md"
            source.write_text("# Guide\n\n## Ownership", encoding="utf-8")
            original = CHECKER.ROOT
            try:
                CHECKER.ROOT = root
                self.assertIsNone(CHECKER.check_link(source, "#ownership"))
                self.assertIn("missing anchor", CHECKER.check_link(source, "#missing") or "")
            finally:
                CHECKER.ROOT = original


if __name__ == "__main__":
    unittest.main()
