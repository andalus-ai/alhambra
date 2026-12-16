# ky_project_sqlite package instructions

- Keep this as an optional adapter implementing the existing Project
  `ProjectPortfolioReadPort`; do not introduce a parallel database contract.
- Depend only on `alhambra_data.Database` and Project's portable read models.
  Keep concrete SQLite engines in optional host-selected adapter packages.
- Never open/close the host database, select file paths, configure encryption,
  run database-global migrations or own backup/restore.
- Enforce tenant and workspace predicates in every SQL read and mutation.
  Project IDs are scoped by the composite tenant/workspace/project key.
- Map tenant/workspace identity from persisted columns, never from the request.
- Use bound SQL parameters for all user-controlled values; do not interpolate.
- Treat malformed persisted payloads as errors, never empty portfolios.
- Persistence helpers are not authorization or domain command handlers. The
  host authorizes writes and wraps reads in the existing authorized read port.
- Do not claim pagination, RLS, encryption, synchronization or device durability
  until the corresponding contracts and platform evidence exist.
- Run package formatting, analysis and tests; report any unavailable checks.
