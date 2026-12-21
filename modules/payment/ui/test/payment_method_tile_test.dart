import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:alhambra_payment_ui/alhambra_payment_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const method = PaymentMethod(
    id: 'card_1',
    label: 'Personal Visa •• 4821',
    subtitle: 'Local demo metadata only',
    type: PaymentMethodType.card,
    isDefault: true,
  );

  testWidgets('atomic method icon renders the selected category', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: PaymentMethodTypeIcon(type: PaymentMethodType.card),
      ),
    ));

    expect(find.byIcon(Icons.credit_card), findsOneWidget);
  });

  testWidgets('composite tile renders metadata and host labels', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PaymentMethodTile(
          method: method,
          defaultLabel: 'Utama',
          selected: true,
          selectedLabel: 'Dipilih',
          onTap: () => tapped = true,
        ),
      ),
    ));

    expect(find.text(method.label), findsOneWidget);
    expect(find.text(method.subtitle), findsOneWidget);
    expect(find.text('Utama'), findsOneWidget);
    expect(find.bySemanticsLabel('Dipilih'), findsOneWidget);
    await tester.tap(find.byType(ListTile));
    expect(tapped, isTrue);
  });

  testWidgets('composite omits default marker when host does not provide a label', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: PaymentMethodTile(method: method),
      ),
    ));

    expect(find.text('Default'), findsNothing);
  });
}
