# Project portfolio host-composed read UI M2.8

## Delivered

- Adds `ProjectPortfolioReadScreen`, a host-composed Flutter consumer of the M2.7 async portfolio provider.
- Renders loading, transport/adapter failure with retry, empty portfolio, empty filtered results, and loaded records.
- Provides client-side search across project name, client and owner, plus delivery-health filtering.
- Supports pull-to-refresh and an explicit retry action. Both replace the read session before requesting a fresh snapshot.
- Adds widget tests for loaded/filter behavior, empty state, and retry after a failed read.

## Boundaries

- The screen reads only `ProjectPortfolioRecord` through `projectPortfolioRecordsProvider`.
- It does not import Kaysir, LocalDB, the legacy synchronous portfolio provider, demo repositories, or legacy Project widgets.
- The host must override `projectPortfolioReadPortProvider` and `projectPortfolioReadScopeProvider`. The defaults remain fail-closed.
- Search and health filtering are presentation-local in this first migration slice. Legacy saved views, domain readiness/gap filters, table column profiles, local create/edit flows, and detail navigation remain in the existing app screens and are not silently discarded or claimed as migrated.
- This screen is an embeddable UI component, not a second plugin runtime and not yet wired as the default route. The product host should embed it only after supplying trusted scope and an authorized read adapter.

## Validation

- Widget tests are added but have not been executed in this workflow.
- The M2.7 Package Architecture Guardrails run was still queued at the time of this change; no CI success is claimed.
- Run `flutter test modules/project/ky_project_management/test/project_portfolio_read_screen_test.dart` and the repository architecture workflow before merging.
