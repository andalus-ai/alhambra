# Dart package boundary scanner nested-comment correctness M25

## Problem

Dart block comments can be nested. The M24 scanner stopped at the first closing delimiter, which could resume scanning while still inside an outer comment. Directive-looking text later in that comment could therefore be reported as a real import or export.

## Changes

- Make block-comment skipping depth-aware and consume the complete outer comment.
- Preserve line-comment behavior and the existing string/directive scanning flow.
- Add regressions for nested comments containing fake directives and nested comments between a directive keyword and its URI.

## Validation

The focused regression suite is `python3 -m unittest scripts/architecture/test_check_packages.py`. CI remains the authoritative validation for the PR; no local test result is claimed here.

## Scope

This is a narrow lexer correctness fix. The scanner remains a targeted lexical inventory, not a full Dart parser, package-config resolver or proof of runtime dependency availability. Existing package-boundary findings remain actionable and are not suppressed by this change.
