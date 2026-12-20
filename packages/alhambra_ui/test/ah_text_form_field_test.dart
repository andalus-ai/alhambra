import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AH text form field renders labels and forwards changes', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final values = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            child: AHTextFormField(
              label: 'Product name',
              hint: 'Enter a name',
              controller: controller,
              onChanged: values.add,
              prefixIcon: const Icon(Icons.inventory_2),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Product name'), findsOneWidget);
    expect(find.text('Enter a name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Coffee');
    expect(values, contains('Coffee'));
    expect(controller.text, 'Coffee');
  });

  testWidgets('AH text form field supports validation and disabled state', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: const AHTextFormField(
              label: 'Required field',
              enabled: false,
              validator: _required,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(TextFormField), findsOneWidget);
    expect(tester.widget<TextFormField>(find.byType(TextFormField)).enabled,
        isFalse);
    expect(formKey.currentState!.validate(), isFalse);
  });

  testWidgets('legacy AlhambraTextField remains compatible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AlhambraTextField(
            label: 'Legacy field',
            initialValue: 'existing',
          ),
        ),
      ),
    );

    expect(find.text('Legacy field'), findsOneWidget);
    expect(find.text('existing'), findsOneWidget);
  });
}

String? _required(String? value) =>
    value == null || value.isEmpty ? 'Required' : null;
