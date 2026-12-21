"""Unit tests for the catalog discovery CLI."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts" / "architecture"))

import discover_capabilities  # noqa: E402


class CapabilityDiscoveryTests(unittest.TestCase):
    def test_package_search_uses_registered_inventory(self) -> None:
        result = discover_capabilities.discover("alhambra_supply_chain_inventory_domain", "package")
        self.assertTrue(any(
            item.get("path") == "packages/alhambra_supply_chain_inventory_domain/pubspec.yaml"
            for item in result["packages"]
        ))
        self.assertEqual(result["modules"], [])

    def test_module_search_finds_fnb_family(self) -> None:
        result = discover_capabilities.discover("food and beverage", "module")
        self.assertTrue(any(item.get("id") == "fnb" for item in result["modules"]))

    def test_documented_relationships_are_discoverable(self) -> None:
        edges = discover_capabilities.related("module:fnb", {"composes"}, False)
        self.assertTrue(any(edge.get("to") == "module:commerce" for edge in edges))
        self.assertTrue(all(edge.get("status") == "documented" for edge in edges))

    def test_unknown_graph_node_fails_closed(self) -> None:
        with self.assertRaises(ValueError):
            discover_capabilities.related("module:does-not-exist", set(), True)


if __name__ == "__main__":
    unittest.main()
