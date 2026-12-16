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

    def test_directive_like_text_in_comments_and_strings_is_ignored(self):
        self.write_source('''/*
import 'package:not_a_dependency/not_a_dependency.dart';
export '../outside.dart';
*/
const sample = """
import 'package:also_not_a_dependency/also_not_a_dependency.dart';
""";
void main() {
  final text = "export 'missing.dart';";
}
''')
        self.assertEqual([], validate_source_boundaries(self.root, self.packages))

    def test_conditional_import_checks_each_uri(self):
        self.write_source(
            "import 'package:alhambra_core/core.dart' "
            "if (dart.library.io) 'src/native.dart';\\n"
        )
        (self.package_dir / "lib" / "src").mkdir()
        (self.package_dir / "lib" / "src" / "native.dart").write_text(
            "class Native {}\\n", encoding="utf-8"
        )
        self.assertEqual([], validate_source_boundaries(self.root, self.packages))

    def test_nested_block_comments_are_skipped_until_outer_close(self):
        self.write_source("""/*
/* nested comment */
import 'package:not_a_dependency/not_a_dependency.dart';
*/
import 'package:alhambra_core/core.dart';
""")
        self.assertEqual([], validate_source_boundaries(self.root, self.packages))

    def test_nested_comment_inside_directive_does_not_expose_fake_uri(self):
        self.write_source("""import /* outer /* nested */ still outer */
'package:alhambra_core/core.dart';
""")
        self.assertEqual([], validate_source_boundaries(self.root, self.packages))


    def test_issue_baseline_accepts_known_and_reports_new_and_stale(self):
        from check_packages import load_issue_baseline
        baseline = self.root / "baseline.json"
        baseline.write_text(
            '{"schemaVersion": 1, "issues": ["known issue", "resolved issue"]}',
            encoding="utf-8",
        )
        known = load_issue_baseline(baseline)
        current = {"known issue", "new issue"}
        self.assertEqual({"new issue"}, current - known)
        self.assertEqual({"resolved issue"}, known - current)

    def test_issue_baseline_rejects_duplicate_signatures(self):
        from check_packages import load_issue_baseline
        baseline = self.root / "baseline.json"
        baseline.write_text(
            '{"schemaVersion": 1, "issues": ["same", "same"]}',
            encoding="utf-8",
        )
        with self.assertRaises(ValueError):
            load_issue_baseline(baseline)


if __name__ == "__main__":
    unittest.main()
