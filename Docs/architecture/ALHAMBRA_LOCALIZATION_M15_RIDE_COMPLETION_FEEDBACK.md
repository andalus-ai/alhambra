# Passenger localization M15 — ride completion and passenger feedback

## Scope

Localize ride completion/receipt presentation and the post-trip rating form. The repository currently has no dedicated cancellation-reason sheet or structured cancellation reason model; cancellation reason workflows are explicitly deferred rather than fabricated in this milestone.

## Ride completion

- Localize receipt/completion headings, arrival and thank-you messages, route marker labels, distance/duration labels, payment caption, total fare, receipt/invoice actions, download confirmation and rating CTA.
- Keep currency policy explicit: the existing IDR receipt formatter remains tied to the transaction currency and is not inferred from UI locale.
- Keep trip identifiers, route/address values, ride option names and payment method values as data. A future typed payment-method contract should replace the current display-string field.

## Passenger feedback

- Localize rating prompt, optional comment hint, photo action, submission action, confirmation and return-home action.
- Replace translated string tags in provider state with stable `FeedbackTag` enum identifiers. Resolve those identifiers to generated localization getters only in the presentation layer.
- Star values, comment text and analytics payloads remain locale-neutral.

## Validation

Run Flutter localization generation, ARB validation, focused formatting, isolated localization tests and full Passenger analysis/tests. M14 CI run #237 confirmed ARB validation and generated-usage checks passed, but formatting checks failed; shared localization package formatting also failed. This milestone retains the checks and does not claim those failures are resolved.
