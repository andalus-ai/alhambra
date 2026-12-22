# F&B Unified Design-System Extraction — M8 Icon Badge

## Audit

Two capability areas independently implemented the same atomic visual primitive:

- `RestaurantIconBadge` in `modules/fnb/ky_restaurant` uses a caller-supplied foreground/background pair, icon size, intrinsic padding and corner radius. `RestaurantCardHeader` composes it with F&B title/subtitle/trailing content.
- `POSIconBadge` in `modules/commerce/point_of_sales/cashier/widgets/pos_ui.dart` uses a fixed square size, icon size and optional colors. `TonalIconBadge` composes it with Commerce tone resolution.

The icon badge itself has no F&B/POS meaning. Tone selection, status mapping, and card/header composition remain consumer-owned.

## Shared primitive

Add `AHIconBadge` to `packages/alhambra_ui` with:

- theme semantic defaults (`secondaryContainer` / `onSecondaryContainer`);
- optional explicit foreground/background colors;
- fixed square sizing or intrinsic padding;
- configurable icon size and corner radius;
- optional icon semantic label.

The component does not resolve domain tones, infer status, navigate, or own actions.

## Consumer migration

- `RestaurantIconBadge` remains a source-compatible facade and delegates to `AHIconBadge`.
- `POSIconBadge` remains a source-compatible facade and delegates to `AHIconBadge`.
- `TonalIconBadge` remains Commerce-owned and continues resolving its tone before passing colors through the POS facade.
- `RestaurantCardHeader` remains F&B-owned composite presentation.

## Tests and validation

Focused shared widget tests cover theme defaults, custom colors, fixed sizing, intrinsic padding, radius and semantic label. Tests are authored; no local Flutter test or analyzer run is claimed.
