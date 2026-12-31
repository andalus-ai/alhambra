import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../navigation/admin_navigation_composer.dart';

void main() {
  const hostSection = NavigationSection(
    id: 'workspace',
    label: 'Workspace',
    items: [
      NavigationItem(id: 'workspace.home', label: 'Home'),
    ],
  );

  const commerceContribution = NavigationSection(
    id: 'workspace',
    label: 'Workspace',
    items: [
      NavigationItem(id: 'commerce.orders', label: 'Orders'),
    ],
  );

  const financeContribution = NavigationSection(
    id: 'finance',
    label: 'Finance',
    items: [
      NavigationItem(id: 'finance.ledger', label: 'Ledger'),
    ],
  );

  test('composes contributions by stable section and item IDs', () {
    final sections = AdminNavigationComposer.compose(
      hostSections: const [hostSection],
      contributions: const [commerceContribution, financeContribution],
    );

    expect(sections.map((section) => section.id), ['workspace', 'finance']);
    expect(
      sections.first.items.map((item) => item.id),
      ['workspace.home', 'commerce.orders'],
    );
    expect(sections.last.items.single.label, 'Ledger');
  });

  test('omits empty sections', () {
    final sections = AdminNavigationComposer.compose(
      hostSections: const [
        NavigationSection(id: 'empty', label: 'Empty', items: []),
        hostSection,
      ],
    );

    expect(sections.map((section) => section.id), ['workspace']);
  });

  test('rejects duplicate item IDs across contributions', () {
    expect(
      () => AdminNavigationComposer.compose(
        hostSections: const [hostSection],
        contributions: const [
          NavigationSection(
            id: 'commerce',
            label: 'Commerce',
            items: [
              NavigationItem(id: 'workspace.home', label: 'Duplicate'),
            ],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('rejects conflicting labels for the same section ID', () {
    expect(
      () => AdminNavigationComposer.compose(
        hostSections: const [hostSection],
        contributions: const [
          NavigationSection(
            id: 'workspace',
            label: 'Different label',
            items: [
              NavigationItem(id: 'workspace.settings', label: 'Settings'),
            ],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });
}
