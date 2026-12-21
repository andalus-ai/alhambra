import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from audit_package_dependencies import audit, strongly_connected_components


class PackageDependencyAuditTest(unittest.TestCase):
    def test_detects_undeclared_production_import_and_observed_cycle(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            a = root / "packages" / "a"
            b = root / "packages" / "b"
            for package in (a, b):
                (package / "lib").mkdir(parents=True)
            (a / "pubspec.yaml").write_text("name: package_a\n", encoding="utf-8")
            (b / "pubspec.yaml").write_text("name: package_b\n", encoding="utf-8")
            (a / "lib" / "a.dart").write_text("import 'package:package_b/b.dart';\n", encoding="utf-8")
            (b / "lib" / "b.dart").write_text("import 'package:package_a/a.dart';\n", encoding="utf-8")

            result = audit(root)
            self.assertEqual(2, result["summary"]["undeclaredProductionImportCount"])
            self.assertEqual([["package_a", "package_b"]], result["observedDependencyCycles"])

    def test_dev_dependencies_do_not_satisfy_production_imports(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            app = root / "packages" / "app"
            dependency = root / "packages" / "dep"
            (app / "lib").mkdir(parents=True)
            (dependency / "lib").mkdir(parents=True)
            (app / "pubspec.yaml").write_text(
                "name: app\ndev_dependencies:\n  dep:\n    path: ../dep\n",
                encoding="utf-8",
            )
            (dependency / "pubspec.yaml").write_text("name: dep\n", encoding="utf-8")
            (dependency / "lib" / "dep.dart").write_text("class Dep {}\n", encoding="utf-8")
            (app / "lib" / "app.dart").write_text("import 'package:dep/dep.dart';\n", encoding="utf-8")

            result = audit(root)
            self.assertEqual(1, result["summary"]["undeclaredProductionImportCount"])

    def test_test_imports_are_not_reported_as_production_dependency_gaps(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            app = root / "packages" / "app"
            dependency = root / "packages" / "dep"
            (app / "test").mkdir(parents=True)
            (dependency / "lib").mkdir(parents=True)
            (app / "pubspec.yaml").write_text("name: app\ndev_dependencies:\n  dep:\n    path: ../dep\n", encoding="utf-8")
            (dependency / "pubspec.yaml").write_text("name: dep\n", encoding="utf-8")
            (dependency / "lib" / "dep.dart").write_text("class Dep {}\n", encoding="utf-8")
            (app / "test" / "app_test.dart").write_text("import 'package:dep/dep.dart';\n", encoding="utf-8")

            result = audit(root)
            self.assertEqual(0, result["summary"]["undeclaredProductionImportCount"])
            self.assertEqual([], result["observedDependencyCycles"])

    def test_scc_finds_only_multi_node_or_self_cycles(self):
        graph = {"a": {"b"}, "b": {"a", "c"}, "c": set(), "d": {"d"}}
        self.assertEqual([["a", "b"], ["d"]], strongly_connected_components(graph))


if __name__ == "__main__":
    unittest.main()
