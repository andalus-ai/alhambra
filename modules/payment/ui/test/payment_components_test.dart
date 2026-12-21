import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:alhambra_payment_ui/alhambra_payment_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const instrument = PaymentInstrument(
    id: 'instrument_1',
    type: PaymentInstrumentType.card,
    displayName: 'Personal card',
    provider: 'example',
    providerReference: 'opaque_ref_1',
    brand: 'Visa',
    lastFour: '4821',
    isDefault: true,
  );

  testWidgets('atomic status mark exposes the host-provided label', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: PaymentStatusMark(
          status: PaymentStatus.processing,
          label: 'Sedang diproses',
        ),
      ),
    ));

    expect(find.text('Sedang diproses'), findsOneWidget);
    expect(find.bySemanticsLabel('Sedang diproses'), findsOneWidget);
  });

  testWidgets('composite instrument tile composes metadata and status', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PaymentInstrumentTile(
          instrument: instrument,
          selected: true,
          status: PaymentStatus.captured,
          statusLabel: 'Berhasil',
          onTap: () => tapped = true,
        ),
      ),
    ));

    expect(find.text('Personal card'), findsOneWidget);
    expect(find.text('Visa · •••• 4821 · Default'), findsOneWidget);
    expect(find.text('Berhasil'), findsOneWidget);
    await tester.tap(find.byType(ListTile));
    expect(tapped, isTrue);
  });
}
