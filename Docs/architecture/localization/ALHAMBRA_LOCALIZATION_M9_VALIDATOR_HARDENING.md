# Passenger ARB validator hardening M9

## Scope

M9 makes the Passenger catalog contract itself testable and rejects ambiguous JSON before Flutter code generation.

## Changes

- Reject duplicate JSON keys using an object-pairs hook. Python's default JSON decoder otherwise silently keeps the last occurrence.
- Preserve the validator's existing locale-tag, key-parity, non-empty-message and placeholder-name/type checks.
- Add standard-library unit tests for valid catalogs, missing and extra keys, locale mismatch, empty messages, placeholder mismatch, malformed placeholder metadata, non-object roots and duplicate keys.
- Run the tests in the focused Passenger localization CI job before validating the real catalog.

## Commands

From `modules/passenger`:

```sh
python3 -m unittest discover -s scripts -p 'test_validate_arb_catalogs.py' -v
python3 scripts/validate_arb_catalogs.py
```

These tests cover the Python catalog validator. Flutter `gen-l10n` remains responsible for validating ICU syntax and producing the generated Dart API.
