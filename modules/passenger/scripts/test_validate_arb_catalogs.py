"""Unit tests for Passenger ARB catalog validation."""

from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from validate_arb_catalogs import load, validate


class PassengerArbValidatorTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.TemporaryDirectory()
        self.catalog_dir = Path(self.temp_dir.name)

    def tearDown(self) -> None:
        self.temp_dir.cleanup()

    def write_catalog(self, name: str, content: str) -> None:
        (self.catalog_dir / name).write_text(content, encoding="utf-8")

    def write_pair(
        self,
        english: dict[str, object] | None = None,
        indonesian: dict[str, object] | None = None,
    ) -> None:
        base = english or {
            "@@locale": "en",
            "greeting": "Hello {name}",
            "@greeting": {
                "placeholders": {"name": {"type": "String"}},
            },
        }
        translated = indonesian or {
            "@@locale": "id",
            "greeting": "Halo {name}",
            "@greeting": {
                "placeholders": {"name": {"type": "String"}},
            },
        }
        self.write_catalog("passenger_en.arb", json.dumps(base))
        self.write_catalog("passenger_id.arb", json.dumps(translated))

    def test_accepts_matching_locale_keys_and_placeholder_types(self) -> None:
        self.write_pair()
        validate(self.catalog_dir, "passenger_en.arb")

    def test_rejects_missing_translation_key(self) -> None:
        self.write_pair(
            indonesian={"@@locale": "id", "anotherMessage": "Pesan"},
        )
        with self.assertRaisesRegex(ValueError, "missing keys"):
            validate(self.catalog_dir, "passenger_en.arb")

    def test_rejects_unexpected_translation_key(self) -> None:
        self.write_pair(
            indonesian={
                "@@locale": "id",
                "greeting": "Halo {name}",
                "anotherMessage": "Pesan",
                "@greeting": {
                    "placeholders": {"name": {"type": "String"}},
                },
            },
        )
        with self.assertRaisesRegex(ValueError, "unexpected keys"):
            validate(self.catalog_dir, "passenger_en.arb")

    def test_rejects_placeholder_contract_mismatch(self) -> None:
        self.write_pair(
            indonesian={
                "@@locale": "id",
                "greeting": "Halo {name}",
                "@greeting": {
                    "placeholders": {"name": {"type": "int"}},
                },
            },
        )
        with self.assertRaisesRegex(ValueError, "placeholder contract differs"):
            validate(self.catalog_dir, "passenger_en.arb")

    def test_rejects_wrong_locale_tag(self) -> None:
        self.write_pair(
            indonesian={
                "@@locale": "en",
                "greeting": "Halo {name}",
                "@greeting": {
                    "placeholders": {"name": {"type": "String"}},
                },
            },
        )
        with self.assertRaisesRegex(ValueError, "locale"):
            validate(self.catalog_dir, "passenger_en.arb")

    def test_rejects_empty_translation(self) -> None:
        self.write_pair(
            indonesian={
                "@@locale": "id",
                "greeting": "",
                "@greeting": {
                    "placeholders": {"name": {"type": "String"}},
                },
            },
        )
        with self.assertRaisesRegex(ValueError, "non-empty string"):
            validate(self.catalog_dir, "passenger_en.arb")

    def test_rejects_duplicate_json_keys(self) -> None:
        path = self.catalog_dir / "duplicate.arb"
        path.write_text('{"@@locale":"en","title":"One","title":"Two"}', encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "duplicate JSON key"):
            load(path)

    def test_rejects_non_object_arb_root(self) -> None:
        path = self.catalog_dir / "array.arb"
        path.write_text('["not", "an", "object"]', encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "root must be a JSON object"):
            load(path)

    def test_rejects_invalid_placeholder_metadata(self) -> None:
        self.write_pair(
            indonesian={
                "@@locale": "id",
                "greeting": "Halo {name}",
                "@greeting": {"placeholders": ["name"]},
            },
        )
        with self.assertRaisesRegex(ValueError, "placeholders must be an object"):
            validate(self.catalog_dir, "passenger_en.arb")


if __name__ == "__main__":
    unittest.main()
