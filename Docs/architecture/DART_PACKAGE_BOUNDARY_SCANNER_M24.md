# Dart package boundary scanner correctness M24

## Problem

The package architecture validator previously used a multiline regular expression to find Dart `import` and `export` directives. That approach could interpret directive-looking text inside block comments and multiline string literals as real source directives. A false positive in a lexical inventory can create large, misleading reports and waste remediation effort.

## Changes

- Replace regex-only directive discovery with a small lexical scanner that skips line/block comments and ordinary, raw-compatible, escaped and triple-quoted string literals.
- Recognize top-level Dart `import` and `export` directives only.
- Extract all URI literals from a directive, including conditional import/export alternatives, while ignoring comments.
- Preserve existing checks for undeclared runtime dependencies, downstream product imports, relative paths escaping `lib/`, and missing relative exports.
- Add regression tests for directive-like text in comments/strings and conditional imports.

## Scope and limitations

The scanner handles nested Dart block comments as well as line comments and string literals. See [M25](DART_PACKAGE_BOUNDARY_SCANNER_M25.md) for the nested-comment regression. It remains a targeted lexical scanner, not a complete Dart parser. It intentionally recognizes the Dart directive syntax needed for package boundary checks and should be kept covered by fixtures as syntax support evolves. It does not resolve package configuration, generated sources, conditional compilation semantics or transitive package availability.

The current repository-wide inventory still reports real and potentially real boundary issues across legacy and maintained package trees. This milestone does not waive those findings, add blanket dependencies, or change package readiness classification. After this scanner is validated, the next step is to group remaining findings by package owner and capability, then remediate them without weakening the guardrail.
