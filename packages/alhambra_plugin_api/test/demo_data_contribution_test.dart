import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fixture data is immutable at the top level', () {
    final fixture = DemoDataFixture(
      id: 'sample-1',
      data: {'kind': 'sample', 'synthetic': true},
    );

    expect(
      () => fixture.data['kind'] = 'changed',
      throwsUnsupportedError,
    );
  });

  test('contributors expose stable plugin identity and schema', () {
    final contributor = _Contributor();

    expect(contributor.demoDataContributorId, 'example.catalog');
    expect(contributor.demoDataSchemaVersion, 1);
    expect(contributor.demoDataFixtures.single.id, 'sample-1');
  });
}

final class _Contributor implements DemoDataContributor {
  @override
  String get demoDataContributorId => 'example.catalog';

  @override
  int get demoDataSchemaVersion => 1;

  @override
  List<DemoDataFixture> get demoDataFixtures => [
        DemoDataFixture(
          id: 'sample-1',
          data: {'kind': 'catalog-item', 'synthetic': true},
        ),
      ];
}
