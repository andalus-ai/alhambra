import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cache_consumer_inventory import markdown_report, scan


class CacheConsumerInventoryTest(unittest.TestCase):
    def test_finds_public_imports_symbols_and_possible_clear_calls(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "packages" / "feature" / "lib" / "store.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "import 'package:alhambra_data/alhambra_data.dart';\\n"
                "late CacheNamespace namespace;\\n"
                "final CacheKeyScope scoped = CacheKeyScope(cache: namespace, scope: 'feature');\\n"
                "Future<void> reset() => namespace.clear();\\n",
                encoding="utf-8",
            )
            result = scan(root)
            self.assertEqual(1, result["summary"]["candidateFileCount"])
            candidate = result["candidates"][0]
            self.assertEqual("package:feature", candidate["owner"])
            self.assertTrue(candidate["importsCachePackage"])
            self.assertIn(2, candidate["symbols"]["CacheNamespace"])
            self.assertIn(3, candidate["symbols"]["CacheKeyScope"])
            self.assertEqual([4], candidate["possibleClearCalls"])
            self.assertIn("manual-review-required", result["scannerMode"])
            self.assertIn("packages/feature/lib/store.dart", markdown_report(result))

    def test_finds_internal_cache_imports_without_public_import(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "packages" / "adapter" / "lib" / "cache.dart"
            source.parent.mkdir(parents=True)
            source.write_text(
                "import 'package:alhambra_data/src/cache/memory_cache.dart';\\n"
                "final cache = MemoryCache();\\n",
                encoding="utf-8",
            )
            result = scan(root)
            self.assertEqual(1, result["summary"]["candidateFileCount"])
            self.assertFalse(result["candidates"][0]["importsCachePackage"])
            self.assertEqual(
                ["package:alhambra_data/src/cache/memory_cache.dart"],
                result["candidates"][0]["cacheImports"],
            )

    def test_ignores_comments_and_generated_files(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            package = root / "packages" / "feature" / "lib"
            package.mkdir(parents=True)
            (package / "comment.dart").write_text(
                "// CacheNamespace and CacheKeyScope are mentioned here\\n"
                "/* Cache is not a live reference */\\n"
                "const note = 'Cache is a string';\\n",
                encoding="utf-8",
            )
            (package / "generated.g.dart").write_text(
                "final cache = MemoryCache();\\n",
                encoding="utf-8",
            )
            result = scan(root)
            self.assertEqual(0, result["summary"]["candidateFileCount"])

    def test_deterministic_output_and_owner_counts(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for package in ("one", "two"):
                source = root / "packages" / package / "lib" / "cache.dart"
                source.parent.mkdir(parents=True)
                source.write_text("final cache = MemoryCache();\\n", encoding="utf-8")
            first = scan(root)
            second = scan(root)
            self.assertEqual(first, second)
            self.assertEqual({"package:one": 1, "package:two": 1}, first["ownerCounts"])


if __name__ == "__main__":
    unittest.main()
