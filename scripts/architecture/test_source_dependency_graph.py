import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from source_dependency_graph import markdown_report, scan


class SourceDependencyGraphTest(unittest.TestCase):
    def test_records_package_and_relative_import_export_part_edges(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            package = root / "packages" / "sample"
            lib = package / "lib"
            lib.mkdir(parents=True)
            (package / "pubspec.yaml").write_text("name: sample\n", encoding="utf-8")
            (lib / "model.dart").write_text("class Model {}\n", encoding="utf-8")
            (lib / "part.dart").write_text("part of 'sample.dart';\n", encoding="utf-8")
            (lib / "sample.dart").write_text(
                "import 'package:flutter/widgets.dart';\nexport 'model.dart';\npart 'part.dart';\n",
                encoding="utf-8",
            )
            graph = scan(root)
            self.assertTrue(any(e["directive"] == "export" and e["to"] == "file:packages/sample/lib/model.dart" for e in graph["edges"]))
            self.assertTrue(any(e["directive"] == "part" and e["to"] == "file:packages/sample/lib/part.dart" for e in graph["edges"]))
            self.assertTrue(any(e["directive"] == "part_of" and e["to"] == "file:packages/sample/lib/sample.dart" for e in graph["edges"]))
            self.assertEqual(1, graph["summary"]["packageCount"])
            self.assertEqual(0, graph["summary"]["unresolvedEdgeCount"])

    def test_records_manifest_path_and_external_dependency_edges(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            core = root / "packages" / "core"
            app = root / "packages" / "app"
            (core / "lib").mkdir(parents=True)
            (app / "lib").mkdir(parents=True)
            (core / "pubspec.yaml").write_text("name: sample_core\n", encoding="utf-8")
            (app / "pubspec.yaml").write_text(
                "name: sample_app\ndependencies:\n"
                "  sample_core:\n    path: ../core\n"
                "  collection: ^1.18.0\n",
                encoding="utf-8",
            )
            graph = scan(root)
            deps = [e for e in graph["edges"] if e["directive"] == "pubspec_dependencies"]
            self.assertTrue(any(e["from"] == "package:sample_app" and e["to"] == "package:sample_core" for e in deps))
            self.assertTrue(any(e["to"] == "external-package:collection" for e in deps))
            # Manifest edges intentionally have no Dart source line. They must
            # still participate in deterministic graph sorting.
            self.assertTrue(all("line" not in edge for edge in deps))
            self.assertEqual(0, graph["summary"]["unresolvedEdgeCount"])

    def test_resolves_package_root_entrypoint_and_records_directive_line(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            dependency = root / "packages" / "sample"
            consumer = root / "apps" / "consumer"
            (dependency / "lib").mkdir(parents=True)
            (consumer / "lib").mkdir(parents=True)
            (dependency / "pubspec.yaml").write_text("name: sample\n", encoding="utf-8")
            (dependency / "lib" / "sample.dart").write_text("class Sample {}\n", encoding="utf-8")
            (consumer / "pubspec.yaml").write_text("name: consumer\n", encoding="utf-8")
            source = consumer / "lib" / "main.dart"
            source.write_text(
                "// package import is on line 2\nimport 'package:sample';\n",
                encoding="utf-8",
            )

            graph = scan(root)
            edge = next(e for e in graph["edges"] if e["uri"] == "package:sample")
            self.assertEqual("file:packages/sample/lib/sample.dart", edge["to"])
            self.assertEqual("resolved", edge["status"])
            self.assertEqual(2, edge["line"])
            self.assertEqual(0, graph["summary"]["unresolvedEdgeCount"])

    def test_records_missing_local_uri_and_registration_markers(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "modules" / "commerce" / "screen.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "import 'missing.dart';\nfinal route = GoRoute(path: '/orders');\n"
                "final provider = ChangeNotifierProvider(create: (_) => Store());\n",
                encoding="utf-8",
            )
            graph = scan(root)
            self.assertTrue(any(e["status"] == "local-file-not-found" for e in graph["edges"]))
            self.assertEqual("legacy-module:commerce", graph["registrations"][0]["owner"])
            self.assertIn("GoRoute", graph["registrations"][0]["routes"])
            self.assertIn("ChangeNotifierProvider", graph["registrations"][0]["providers"])
            self.assertEqual(
                [
                    {"category": "routes", "marker": "GoRoute", "line": 2},
                    {"category": "providers", "marker": "ChangeNotifierProvider", "line": 3},
                ],
                graph["registrations"][0]["occurrences"],
            )
            self.assertIn("manual-review-required", markdown_report(graph))

    def test_detects_router_shell_and_provider_override_markers(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "apps" / "host" / "lib" / "app.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "final router = GoRouter(routes: [\n"
                "  ShellRoute(routes: []),\n"
                "]);\n"
                "final scope = ProviderScope(overrides: [\n"
                "  repositoryProvider.overrideWithValue(FakeRepository()),\n"
                "]);\n",
                encoding="utf-8",
            )
            graph = scan(root)
            registration = graph["registrations"][0]
            self.assertIn("GoRouter", registration["routes"])
            self.assertIn("ShellRoute", registration["routes"])
            self.assertIn("ProviderScope", registration["providers"])
            self.assertIn("overrideWithValue", registration["providers"])
            self.assertTrue(any(
                item["marker"] == "overrideWithValue" and item["line"] == 5
                for item in registration["occurrences"]
            ))


    def test_detects_persistence_and_serialization_compatibility_markers(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "modules" / "finance" / "repository.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "final json = model.toJson();\n"
                "final decoded = jsonDecode(payload);\n"
                "class InvoiceAdapter extends TypeAdapter<Invoice> {}\n"
                "final prefs = await SharedPreferences.getInstance();\n"
                "final db = await openDatabase(path, version: 2);\n"
                "final schema = DriftDatabase(tables: []);\n"
                "final secure = FlutterSecureStorage();\n"
                "await file.writeAsString(payload);\n"
                "final hive = await Hive.openBox('finance');\n"
                "final prefsAsync = SharedPreferencesAsync();\n"
                "await file.writeAsBytes(bytes);\n",
                encoding="utf-8",
            )
            graph = scan(root)
            registration = graph["registrations"][0]
            markers = registration["persistence"]
            for marker in (
                "toJson", "jsonDecode", "TypeAdapter", "SharedPreferences",
                "openDatabase", "DriftDatabase", "FlutterSecureStorage",
                "writeAsString", "Hive.openBox", "SharedPreferencesAsync", "writeAsBytes",
            ):
                self.assertIn(marker, markers)
            shared_preferences_occurrences = [
                item for item in registration["occurrences"]
                if item["marker"].startswith("SharedPreferences")
            ]
            self.assertTrue(shared_preferences_occurrences)
            self.assertTrue(all(item["line"] >= 1 for item in shared_preferences_occurrences))
            report = markdown_report(graph)
            self.assertIn("Persistence and serialization candidates", report)
            self.assertIn("modules/finance/repository.dart", report)

    def test_exact_duplicates_are_candidates_not_semantic_claims(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for name in ("one.dart", "two.dart"):
                (root / name).write_text("class Same {}\n", encoding="utf-8")
            graph = scan(root)
            self.assertEqual(1, graph["summary"]["exactDuplicateGroupCount"])
            self.assertEqual(2, len(graph["exactDuplicateCandidates"][0]["paths"]))

    def test_skips_build_and_dart_tool_directories(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for folder in (".dart_tool", "build", "lib"):
                path = root / folder / "generated.dart"
                path.parent.mkdir(parents=True)
                path.write_text("class Generated {}\n", encoding="utf-8")
            graph = scan(root)
            self.assertEqual(1, graph["summary"]["dartFileCount"])
            self.assertEqual(["lib/generated.dart"], [n["path"] for n in graph["nodes"] if n["kind"] == "dart-source"])


    def test_ignores_imports_inside_line_and_block_comments(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "modules" / "finance" / "legacy.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "// import 'missing_line_comment.dart';\n"
                "/* import 'missing_block_comment.dart'; */\n"
                "/* nested /* export 'missing_nested.dart'; */ comment */\n"
                "import 'real_dependency.dart';\n",
                encoding="utf-8",
            )

            graph = scan(root)
            self.assertEqual(1, len(graph["edges"]))
            self.assertEqual("real_dependency.dart", graph["edges"][0]["uri"])
            self.assertEqual("local-file-not-found", graph["edges"][0]["status"])
            self.assertEqual(4, graph["edges"][0]["line"])

    def test_preserves_comment_markers_inside_uri_strings_and_ignores_comment_tail(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "lib" / "main.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "import 'package:example/path.dart'; // import 'fake.dart';\n"
                "export 'assets/a//b.dart'; /* part 'fake_part.dart'; */\n",
                encoding="utf-8",
            )
            (root / "lib" / "assets").mkdir()
            (root / "lib" / "assets" / "a").mkdir()
            (root / "lib" / "assets" / "a" / "b.dart").write_text("class B {}\n", encoding="utf-8")

            graph = scan(root)
            self.assertCountEqual(
                ["package:example/path.dart", "assets/a//b.dart"],
                [edge["uri"] for edge in graph["edges"]],
            )
            self.assertEqual(0, graph["summary"]["unresolvedEdgeCount"])

    def test_comment_only_source_has_no_directive_edges(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "sample.dart"
            source.write_text(
                "/*\n"
                "import 'not_real.dart';\n"
                "export 'also_not_real.dart';\n"
                "*/\n"
                "// part 'not_a_part.dart';\n",
                encoding="utf-8",
            )
            graph = scan(root)
            self.assertEqual([], graph["edges"])
            self.assertEqual(0, graph["summary"]["unresolvedEdgeCount"])


if __name__ == "__main__":
    unittest.main()
