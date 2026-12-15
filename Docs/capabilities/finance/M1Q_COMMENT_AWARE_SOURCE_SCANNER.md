# M1-Q — Comment-aware Dart dependency scanning

## Purpose

M1-Q hardens the existing shared source dependency graph scanner so commented-out Dart import/export/part examples are not reported as active dependency edges. This improves Finance edge evidence without adding a Finance-specific scanner or changing application runtime behavior.

## Implementation

- `scripts/architecture/source_dependency_graph.py` masks Dart line comments and nested block comments before applying the existing literal directive matcher.
- Comment masking preserves source length and newline characters, so URI offsets and reported line numbers remain aligned with the original source.
- Quoted, raw and multiline strings are left intact; comment markers inside URI strings (for example `assets/a//b.dart`) are not treated as comments.
- The existing scanner, Finance audit derivation and workflow remain the single pipeline.

## Regression coverage

The scanner tests cover:

- import-like text inside line comments;
- import/export-like text inside block comments;
- nested block comments;
- comments before and after real directives;
- comment-only files;
- comment markers inside URI string literals;
- preservation of original directive line numbers.

## Limitations

This remains a lightweight lexical scanner, not a Dart AST/compiler or runtime dependency graph. It does not prove conditional import selection, generated registration, reflection, string-based routes, runtime reachability or external consumers. String interpolation and unusual Dart syntax may still require manual review. The report must continue to label its results as lexical evidence.

## Validation gate

The change is not considered validated until the PR-head Architecture Scanner test suite and Finance dependency graph workflow complete successfully. Review the regenerated Finance artifact and compare unresolved edge dispositions with M1-P. Do not claim a post-fix count until the new artifact is available.

## Safety

No app code, package manifests, dependency versions, persisted schemas, storage keys, routes, providers or plugin registrations are changed.
