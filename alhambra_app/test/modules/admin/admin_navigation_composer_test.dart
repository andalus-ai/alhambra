import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../modules/admin/navigation/admin_navigation_composer.dart';

void main() {
  const host = NavigationSection(
    id: 'workspace',
    label: 'Workspace',
    items: [NavigationItem(id: 'workspace.home', label: 'Home')],
  );

  test('merges matching sections and preserves host/contribution order', () {
    final result = AdminNavigationComposer.compose(
      hostSections: const [host],
      contributions: const [
        NavigationSection(
          id: 'workspace',
          label: 'Workspace',
          items: [NavigationItem(id: 'commerce.orders', label: 'Orders')],
        ),
        NavigationSection(
          id: 'finance',
          label: 'Finance',
          items: [NavigationItem(id: 'finance.ledger', label: 'Ledger')],
        ),
      ],
    );
    expect(result.map((section) => section.id), ['workspace', 'finance']);
    expect(
      result.first.items.map((item) => item.id),
      ['workspace.home', 'commerce.orders'],
    );
  });

  test('omits empty sections', () {
    final result = AdminNavigationComposer.compose(
      hostSections: const [
        NavigationSection(id: 'empty', label: 'Empty', items: []),
        host,
      ],
    );
    expect(result.map((section) => section.id), ['workspace']);
  });

  test('rejects duplicate item IDs', () {
    expect(
      () => AdminNavigationComposer.compose(
        hostSections: const [host],
        contributions: const [
          NavigationSection(
            id: 'other',
            label: 'Other',
            items: [NavigationItem(id: 'workspace.home', label: 'Duplicate')],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('rejects conflicting labels for the same section ID', () {
    expect(
      () => AdminNavigationComposer.compose(
        hostSections: const [host],
        contributions: const [
          NavigationSection(
            id: 'workspace',
            label: 'Wrong label',
            items: [NavigationItem(id: 'workspace.settings', label: 'Settings')],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });
}
