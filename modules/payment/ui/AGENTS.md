# Payment UI contributor guidance

These rules supplement `modules/AGENTS.md` and `modules/payment/AGENTS.md`.

- Depend on `alhambra_payment_core` for typed immutable values; never duplicate Payment enums, lifecycle rules or validation in widgets.
- Keep widgets presentation-only. No provider SDK, HTTP, persistence, authorization, idempotency, money arithmetic or payment state machine in UI code.
- Follow atomic → composite composition: atomic components render one small concern; composites assemble atomics and neutral Flutter primitives for a recognizable payment-domain task.
- Do not move a composite into `packages/alhambra_ui` unless it is genuinely domain-neutral and has multiple capability consumers. Do not create one package per component.
- Accept data and callbacks from the host. The host owns state management, commands, routing, localization, responsive page layout and accessibility policy.
- Keep UI usable in a product that does not include Payment; the host imports this package only when Payment UI is selected.
- Test semantics, labels, selected/disabled states, text scaling and narrow/wide constraints. Avoid embedding untranslated domain copy in reusable components; expose labels or use the host's localization context.
- For saved-method presentation, compose `PaymentMethodTile` from `PaymentMethodTypeIcon`; never duplicate the payment-type icon mapping in host screens.
