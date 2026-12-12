import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('navigation contribution may target a plugin-owned command', () {
    const contribution = NavigationContribution(
      id: 'orders.open',
      ownerId: 'commerce.orders',
      groupId: 'commerce',
      label: 'Orders',
      commandId: 'commerce.orders.open',
    );

    expect(contribution.commandId, 'commerce.orders.open');
    expect(contribution.action, isNull);
  });

  test('navigation contribution rejects ambiguous command and action dispatch',
      () {
    expect(
      () => NavigationContribution(
        id: 'orders.open',
        ownerId: 'commerce.orders',
        groupId: 'commerce',
        label: 'Orders',
        commandId: 'commerce.orders.open',
        action: (_) {},
      ),
      throwsAssertionError,
    );
  });
}
