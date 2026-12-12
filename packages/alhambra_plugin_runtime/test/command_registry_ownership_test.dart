import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CommandRegistry reports and cleans up command ownership', () {
    final registry = CommandRegistry();
    registry.register(
      const AppCommand(id: 'plugin.command', title: 'Plugin command'),
      ownerId: 'plugin.owner',
    );
    registry.register(
      const AppCommand(id: 'core.command', title: 'Core command'),
    );

    expect(registry.ownerOf('plugin.command'), 'plugin.owner');
    expect(registry.ownerOf('core.command'), 'core');
    expect(registry.ownerOf('missing.command'), isNull);

    registry.unregisterAllForOwner('plugin.owner');
    expect(registry.ownerOf('plugin.command'), isNull);
    expect(registry.contains('plugin.command'), isFalse);
    expect(registry.ownerOf('core.command'), 'core');
  });
}
