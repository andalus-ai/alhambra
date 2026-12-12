# Admin Experience Implementation M6

**Status:** implementation proposed in PR; Flutter validation must be confirmed by CI.

## Purpose

M6 adds a reusable administration presentation preset alongside the Home experience.
Both are composed over the existing `AppShell` and share its navigation, controller,
responsive scaffold and host ownership boundaries.

## Public API

Exported from `package:alhambra_ui/alhambra_ui.dart`:

- `AdminShell` — wraps the shared `AppShell`.
- `AdminShellConfig` — immutable host configuration and contribution slots.
- `AdminContentLayout` — reusable content layout when a host already owns its frame.
- `AdminLayoutMode` — adaptive, single-column and two-column preferences.

## Contribution slots

The host can compose the following independently-owned surfaces:

| Slot | Typical provider |
| --- | --- |
| Overview | Host or administration module |
| Organization overview | Organization/tenancy module |
| Identity and access | Identity module |
| Module administration | Plugin host/runtime administration UI |
| Audit | Audit/compliance module |
| Operations | Host operations/health module |

These are widgets, not service dependencies. No slot implies that its provider is
installed, enabled, trusted or authorized.

## Layout behavior

- Adaptive mode uses a two-column layout at 960 logical pixels or wider when
  organization, identity/access or operations content is present.
- The primary column contains overview, module administration and audit.
- The supporting column contains organization, identity/access and operations.
- Single-column mode always stacks sections.
- Two-column mode falls back to a single column on narrow screens.
- Content is scrollable, width-constrained and uses configurable section spacing.

The shared `AppShell` remains the only owner of the outer navigation frame.
No Admin-specific navigation registry, shell controller or lifecycle manager is added.

## Security and ownership

- The application host supplies trusted navigation, user/tenant context, data and
  authorization decisions.
- UI visibility and contribution presence are not authorization.
- Every privileged operation and protected data read must be checked by its owning
  service/backend; missing or invalid authority must fail closed.
- The UI package does not load identity, audit, plugin lifecycle or operations data.
- Feature modules must not depend on `AdminShell`; the host places module-owned
  widgets into the appropriate slot.
- Admin layout does not infer roles, permissions, tenancy or module availability.

## Tests

`packages/alhambra_ui/test/admin_shell_test.dart` covers slot rendering, adaptive
column placement, explicit single-column behavior, narrow-screen fallback, empty
composition and reuse of `AppShell`.

## Deferred

- Host/plugin-runtime integration test that activates real administration providers.
- Permission-filtered navigation composition in a trusted host (not in this UI API).
- Persisted layout preferences and migration.
- Product-specific Admin screen migration after parity and authorization review.
