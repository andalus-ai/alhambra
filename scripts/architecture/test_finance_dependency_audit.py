import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from finance_dependency_audit import audit, markdown_report


class FinanceDependencyAuditTest(unittest.TestCase):
    def graph(self):
        return {
            "scannerMode": "literal-uri-regex; manual-review-required",
            "packages": [
                {"name": "money", "directory": "modules/finance/ky_money"},
                {"name": "accounting", "directory": "modules/finance/ky_accounting"},
                {"name": "project", "directory": "modules/project/ky_project"},
                {"name": "commerce", "directory": "modules/commerce/checkout"},
                {"name": "other", "directory": "modules/other/feature"},
            ],
            "nodes": [
                {"id": "package:money", "kind": "dart-package", "directory": "modules/finance/ky_money"},
                {"id": "package:accounting", "kind": "dart-package", "directory": "modules/finance/ky_accounting"},
                {"id": "package:project", "kind": "dart-package", "directory": "modules/project/ky_project"},
                {"id": "package:commerce", "kind": "dart-package", "directory": "modules/commerce/checkout"},
                {"id": "package:other", "kind": "dart-package", "directory": "modules/other/feature"},
                {"id": "file:modules/project/ky_project/lib/repo.dart", "kind": "dart-source", "path": "modules/project/ky_project/lib/repo.dart", "owner": "package:project"},
                {"id": "file:modules/commerce/checkout/lib/adapter.dart", "kind": "dart-source", "path": "modules/commerce/checkout/lib/adapter.dart", "owner": "package:commerce"},
                {"id": "file:modules/finance/ky_money/lib/money.dart", "kind": "dart-source", "path": "modules/finance/ky_money/lib/money.dart", "owner": "package:money"},
                {"id": "file:modules/finance/ky_accounting/lib/ledger.dart", "kind": "dart-source", "path": "modules/finance/ky_accounting/lib/ledger.dart", "owner": "package:accounting"},
                {"id": "file:modules/other/feature/lib/file.dart", "kind": "dart-source", "path": "modules/other/feature/lib/file.dart", "owner": "package:other"},
            ],
            "edges": [
                {"from": "package:accounting", "to": "package:money", "directive": "pubspec_dependencies", "uri": "ky_money", "status": "resolved"},
                {"from": "package:money", "to": "package:accounting", "directive": "pubspec_dependencies", "uri": "ky_accounting", "status": "resolved"},
                {"from": "file:modules/project/ky_project/lib/repo.dart", "to": "file:modules/finance/ky_money/lib/money.dart", "directive": "import", "uri": "package:ky_money/money.dart", "line": 4, "status": "resolved"},
                {"from": "file:modules/commerce/checkout/lib/adapter.dart", "to": "file:modules/finance/ky_accounting/lib/ledger.dart", "directive": "import", "uri": "package:ky_accounting/ledger.dart", "line": 8, "status": "resolved"},
                {"from": "file:modules/other/feature/lib/file.dart", "to": "file:modules/finance/ky_money/lib/money.dart", "directive": "import", "uri": "package:ky_money/money.dart", "line": 2, "status": "resolved"},
                {"from": "file:modules/finance/ky_accounting/lib/ledger.dart", "to": "unresolved:missing.dart", "directive": "import", "uri": "missing.dart", "line": 9, "status": "local-file-not-found"},
            ],
        }

    def test_detects_project_and_commerce_optional_dependency_candidates(self):
        report = audit(self.graph())
        self.assertEqual(2, report["summary"]["optionalityCandidateCount"])
        paths = {item["sourcePath"] for item in report["optionalityCandidates"]}
        self.assertIn("modules/project/ky_project/lib/repo.dart", paths)
        self.assertIn("modules/commerce/checkout/lib/adapter.dart", paths)

    def test_reports_finance_unresolved_edges_and_owner_counts(self):
        report = audit(self.graph())
        self.assertEqual(1, report["summary"]["unresolvedFinanceEdgeCount"])
        self.assertEqual(1, report["countsBySourceOwner"]["package:other"])
        self.assertIn("package:money", report["countsByTargetOwner"])

    def test_detects_package_dependency_cycle(self):
        report = audit(self.graph())
        self.assertEqual(1, report["summary"]["packageCycleCount"])
        self.assertEqual(
            ["package:accounting", "package:money", "package:accounting"],
            report["packageDependencyCycles"][0],
        )

    def test_markdown_explains_policy_candidates_and_limits(self):
        rendered = markdown_report(audit(self.graph()))
        self.assertIn("Project / Commerce optionality candidates", rendered)
        self.assertIn("not proof of no dynamic integration", rendered)
        self.assertIn("Package dependency cycles", rendered)


if __name__ == "__main__":
    unittest.main()
