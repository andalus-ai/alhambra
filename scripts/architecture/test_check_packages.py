import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_packages import validate_source_boundaries


class SourceBoundaryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.package_dir = self.root / "packages" / "sample"
        (self.package_dir / "lib").mkdir(parents=True)
        (self.package_dir / "pubspec.yaml").write_text("name: sample\n", encoding="utf-8")
        self.packages = {
            "sample": {
                "name": "sample",
                "directory": "packages/sample",
                "runtime_dependencies": {"alhambra_core": {"path": "../alhambra_core"}},
            },
            "alhambra_core": {
                "name": "alhambra_core",
                "directory": "packages/alhambra_core",
                "runtime_dependencies": {},
            },
        }

    def tearDown(self):
        self.temp.cleanup()

    def write_source(self, content):
        source = self.package_dir / "lib" / "sample.dart"
        source.write_text(content, encoding="utf-8")
        return source

    def test_declared_package_import_and_existing_export_pass(self):
        (self.package_dir / "lib" / "public.dart").write_text("class PublicType {}\n", encoding="utf-8")
        self.write_source("import 'package:alhambra_core/core.dart';\nexport 'public.dart';\n")
        self.assertEqual([], validate_source_boundaries(self.root, self.packages))

    def test_undeclared_package_import_fails(self):
        self.write_source("import 'package:collection/collection.dart';\n")
        errors = validate_source_boundaries(self.root, self.packages)
        self.assertTrue(any("not a runtime dependency" in error for error in errors))

    def test_downstream_product_import_fails(self):
        self.write_source("import 'package:wayang_builder/builder.dart';\n")
        errors = validate_source_boundaries(self.root, self.packages)
        self.assertTrue(any("downstream product package" in error for error in errors))

    def test_relative_import_cannot_escape_lib(self):
        self.write_source("import '../../other/lib/other.dart';\n")
        errors = validate_source_boundaries(self.root, self.packages)
        self.assertTrue(any("escapes package lib" in error for error in errors))

    def test_missing_relative_export_fails(self):
        self.write_source("export 'missing.dart';\n")
        errors = validate_source_boundaries(self.root, self.packages)
        self.assertTrue(any("does not exist" in error for error in errors))


if __name__ == "__main__":
    unittest.main()
