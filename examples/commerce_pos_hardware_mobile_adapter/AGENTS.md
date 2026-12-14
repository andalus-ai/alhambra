# POS Mobile Hardware Adapter Instructions

- This package is an optional Android/iOS reference adapter for the existing
  `commerce_pos_hardware_plugin` ports.
- Keep camera/vendor dependencies here, never in the POS contract package,
  Alhambra UI, plugin API or plugin runtime.
- Do not claim desktop or Web support from this package. Those require their
  own validation and delivery milestones.
- Never request camera permission or start camera capture during construction,
  plugin discovery, negotiation or activation.
- The host must mount `MobilePOSBarcodeScanner.preview` before calling
  `start()`, own permission UX and stop scanning when the app/feature becomes
  inactive.
- Do not log barcode values, camera frames, raw platform exceptions or
  credentials.
- Preserve barcode payloads exactly; do not trim, normalize or persist them.
- Serialize lifecycle operations and release the controller deterministically.
- A dispose request immediately rejects starts that have not entered the serialized queue; an already-running start must settle before teardown stops and disposes the driver.
- Keep the adapter independently testable through `MobilePOSScannerDriver`.
- Run `flutter pub get`, `flutter analyze --fatal-infos` and
  `flutter test --reporter expanded` in this package.
- Keep the adapter UI surface limited to `package:flutter/widgets.dart`; Material design belongs to the host app.
