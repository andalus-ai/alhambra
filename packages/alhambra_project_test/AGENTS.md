# Instructions for alhambra_project_test

- This package is development/test support only. Never add it as a production dependency.
- Keep the suite black-box and reusable across host implementations; do not depend on app routes, Riverpod globals, private database adapters or UI widgets.
- Use isolated disposable tenant/workspace fixtures. The suite intentionally makes invalid-scope requests.
- Preserve stable machine-readable issue codes and immutable results.
- Never claim database row-level security, honest row mapping, authorization ordering, or multi-process isolation from this suite alone.
- Keep concrete authorization-before-query and policy-failure tests in the owning host adapter package.
- Update README and Docs index when public contract checks change.
