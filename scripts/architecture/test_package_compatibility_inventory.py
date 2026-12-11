import tempfile
import unittest
from pathlib import Path

from package_compatibility_inventory import load_inventory, markdown_report


class PackageCompatibilityInventoryTest(unittest.TestCase):
    def test_captures_declared_dart_flutter_and_publication_metadata(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            package = root / "packages" / "sample"
            package.mkdir(parents=True)
            (package / "pubspec.yaml").write_text(
                "name: sample\nversion: 1.2.3\npublish_to: none\n"
                "environment:\n  sdk: '>=3.4.0 <4.0.0'\n"
                "  flutter: '>=3.22.0'\n",
                encoding="utf-8",
            )
            inventory = load_inventory(root)
            item = inventory["packages"][0]
            self.assertEqual(item["dartSdkConstraint"], ">=3.4.0 <4.0.0")
            self.assertEqual(item["flutterSdkConstraint"], ">=3.22.0")
            self.assertEqual(item["publishTo"], "none")
            self.assertEqual(item["version"], "1.2.3")
            self.assertEqual(item["compatibilityEvidence"], "not established by pubspec.yaml")

    def test_does_not_infer_missing_constraints_or_release_evidence(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            package = root / "packages" / "minimal"
            package.mkdir(parents=True)
            (package / "pubspec.yaml").write_text("name: minimal\n", encoding="utf-8")
            item = load_inventory(root)["packages"][0]
            self.assertEqual(item["dartSdkConstraint"], "not-declared")
            self.assertEqual(item["flutterSdkConstraint"], "not-declared")
            self.assertEqual(item["publishTo"], "pub.dev (Dart default)")
            self.assertIn("not established", markdown_report(load_inventory(root)))

    def test_reports_duplicate_package_names(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for directory in ("first", "second"):
                package = root / "packages" / directory
                package.mkdir(parents=True)
                (package / "pubspec.yaml").write_text("name: duplicate\n", encoding="utf-8")
            inventory = load_inventory(root)
            self.assertEqual(len(inventory["errors"]), 1)


if __name__ == "__main__":
    unittest.main()
