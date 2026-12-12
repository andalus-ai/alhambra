# Home Experience Implementation M5

**Status:** implemented in `alhambra_ui`; validation pending.

## Scope

M5 adds a reusable end-user Home presentation preset over the existing Alhambra application shell. It deliberately does not add a Home plugin, navigation registry, data service, or authorization mechanism.

## Public API

Exported from `package:alhambra_ui/alhambra_ui.dart`:

- `HomeShell` — wraps the existing `AppShell` and passes through its `ShellController` and `NavigationService`.
- `HomeShellConfig` — immutable presentation configuration with host-provided `ShellConfig`, welcome, quick actions, primary content, secondary content, activity and notification slots.
- `HomeContentLayout` — reusable responsive content layout for hosts that already own their outer shell.
- `HomeLayoutMode` — `adaptive`, `singleColumn`, and `twoColumn` preferences.

## Composition example

```dart
HomeShell(
  config: HomeShellConfig(
    shell: ShellConfig(
      title: 'Workspace',
      navigationSections: hostNavigationSections,
      actions: hostActions,
    ),
    welcome: WelcomeSummary(user: currentUser),
    quickActions: [
      CreateProjectAction(onPressed: createProject),
      SearchAction(onPressed: openSearch),
    ],
    primaryContent: assignedWorkView,
    secondaryContent: pinnedModulesView,
    activity: recentActivityView,
    notifications: notificationSummaryView,
    layoutMode: HomeLayoutMode.adaptive,
  ),
)
```

All slot widgets are supplied by the application host or feature modules. Alhambra does not query user, project, notification, analytics, or dashboard data.

## Layout behavior

- Adaptive mode uses a two-column composition at a content width of at least 800 logical pixels and otherwise stacks the slots.
- Single-column mode always stacks all slots.
- Two-column mode requests the two-column composition on wide screens and safely falls back to one column on narrow screens.
- The main column contains welcome, quick actions, primary content and activity.
- The supporting column contains secondary content and notifications.
- Content is scrollable and constrained by `maxContentWidth`; section spacing is configurable.

The outer `AppShell` continues to own navigation and its existing responsive scaffold. This milestone does not replace or duplicate that mechanism.

## Ownership and security

- The host owns trusted navigation configuration, user/tenant context, data loading and authorization.
- Slot visibility is presentation only. It is not proof that a module is installed or that the user is authorized.
- Protected actions and data must be authorized by their owning service/backend.
- Feature modules must not import or depend on `HomeShell`; the host places their widgets in the appropriate slot.
- The UI package remains presentation-only and adds no new package dependency.

## Tests added

`packages/alhambra_ui/test/home_shell_test.dart` covers:

- all supplied slots render;
- adaptive wide layout places supporting content in a second column;
- explicit single-column mode stacks content;
- two-column mode falls back safely at narrow widths;
- empty Home composition;
- HomeShell delegates branding/navigation framing to AppShell.

## Deferred

- Admin experience preset (M6).
- User-persisted layout preferences and layout migration.
- Permission-aware contribution filtering in the trusted host; this UI API intentionally does not implement authorization.
- Plugin-runtime integration test that activates a real module and places its view in Home.
- Migration of any existing product-specific Home screen; host-by-host parity is required first.

## Validation record

Source and tests were added, but this change has not yet been run through Flutter formatter, analyzer, or widget tests in a Flutter environment. CI results must be checked before treating M5 as validated.
