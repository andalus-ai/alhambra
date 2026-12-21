# Kitchen board responsive composition M19

## Goal

Verify that the existing Kitchen Board composite remains mobile-first while
preserving its wider operator workspace layout. This is a presentation and
regression-coverage milestone; it does not replace the board's domain widgets,
controller, durable coordinator or host contracts.

## Existing composition

- KitchenBoardScreen remains the canonical presentation composition.
- Below its configurable wideBreakpoint (default 920 logical pixels), the
  station and ticket panes are composed vertically.
- At and above that breakpoint, the panes are placed side by side and bounded
  by maxContentWidth.
- Station loads, ticket queue, dispatch, detail, pacing, alert and history
  widgets remain independently reusable composites.
- KitchenBoardOperationalScreen continues to wrap this presentation rather
  than copying its responsive layout.

## M19 verification

The screen widget tests now exercise representative logical viewports:

- 390 × 844: narrow mobile, vertical pane order.
- 800 × 900: compact tablet, vertical pane order.
- 1440 × 1000: desktop, side-by-side pane placement.

Each case checks that both primary panes render and that the widget tree
produces no layout exception. The tests intentionally validate composition
rather than pixel-perfect styling or device-specific breakpoints.

## Reuse and ownership

- ky_kitchen owns the Kitchen board workflow composition and its
  capability-specific station/ticket widgets.
- alhambra_ui continues to own generic visual primitives (AH*).
- The host owns shell constraints, safe areas outside the screen, navigation,
  trusted scope and authorization.
- No new responsive framework, UI package, duplicated widget atom or
  persistence dependency is introduced.

## Compatibility

The KitchenBoardScreen and KitchenBoardOperationalScreen public
constructors and default 920-pixel breakpoint remain unchanged. Hosts may
continue to override wideBreakpoint, padding and maxContentWidth.

## Validation

The new widget tests are committed as CI coverage. No local Flutter/Dart
runtime is available in this environment, so formatter, analyzer and test
execution must be confirmed by GitHub Actions before this milestone is
considered validated.
