import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_sdk/alhambra_extension.dart' as extension_api;
import 'package:alhambra_sdk/alhambra_platform.dart';
import 'package:alhambra_sdk/alhambra_sdk.dart';

void main() {
  test('SDK version metadata matches the package version', () {
    expect(AlhambraSdk.version, '0.0.1');
  });

  test('extension compatibility barrel exposes canonical plugin API', () {
    expect(extension_api.AlhambraPlugin, AlhambraPlugin);
  });

  test('platform barrel exposes platform metadata models', () {
    const environment = PlatformEnvironment(
      os: 'linux',
      arch: 'x64',
      userHome: '/home/test',
      appDataDir: '/home/test/.local/share/alhambra',
    );

    expect(environment.os, 'linux');
    expect(ProcessState.stopped, isNotNull);
  });
}
