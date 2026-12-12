import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const surfaceId = 'alhambra.dashboard.home';

  testWidgets('adapts only resolved, labeled custom widgets', (tester) async {
    final registry = InMemoryUiContributionRegistry();
    final registration = registry.register(
      UiCustomWidgetContribution(
        id: 'commerce.orders',
        surfaceId: surfaceId,
        owner: const ContributionOwner(id: 'commerce'),
        builder: (context, contributionContext) => Text(
          'Orders for ${contributionContext.values['workspace']}',
        ),
      ),
    );
    registry.register(
      const UiEmptyStateContribution(
        id: 'commerce.empty',
        surfaceId: surfaceId,
        title: 'Nothing here',
        description: 'No orders',
        owner: ContributionOwner(id: 'commerce'),
      ),
    );
    registry.register(
      UiCustomWidgetContribution(
        id: 'project.tasks',
        surfaceId: 'alhambra.other.surface',
        owner: const ContributionOwner(id: 'project'),
        builder: (_, __) => const Text('Tasks'),
      ),
    );

    final resolver = DefaultUiSurfaceResolver(registry: registry);
    const context = UiContributionContext(
      values: {'workspace': 'north'},
    );
    final resolved = resolver.resolve(
      surfaceId: surfaceId,
      context: context,
    );

    final sections = dashboardSectionsFromResolvedUiContributions(
      contributions: resolved,
      surfaceId: surfaceId,
      context: context,
      metadataByContributionId: const {
        'commerce.orders': DashboardSectionMetadata(
          title: 'Recent orders',
          description: 'Orders awaiting attention',
        ),
      },
    );

    expect(sections, hasLength(1));
    expect(sections.single.id, 'commerce.orders');
    expect(sections.single.title, 'Recent orders');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardComposition(
            profile: DashboardProfile(
              id: 'commerce',
              sectionIds: const ['commerce.orders'],
            ),
            contributions: sections,
          ),
        ),
      ),
    );

    expect(find.text('Recent orders'), findsOneWidget);
    expect(find.text('Orders for north'), findsOneWidget);

    registration.dispose();
    final afterDispose = resolver.resolve(
      surfaceId: surfaceId,
      context: context,
    );
    expect(
      dashboardSectionsFromResolvedUiContributions(
        contributions: afterDispose,
        surfaceId: surfaceId,
        context: context,
        metadataByContributionId: const {
          'commerce.orders': DashboardSectionMetadata(title: 'Recent orders'),
        },
      ),
      isEmpty,
    );

    await registry.dispose();
  });

  test('omits unresolved metadata and rejects unrelated surfaces', () async {
    final registry = InMemoryUiContributionRegistry();
    registry.register(
      UiCustomWidgetContribution(
        id: 'finance.cashflow',
        surfaceId: surfaceId,
        owner: const ContributionOwner(id: 'finance'),
        builder: (_, __) => const SizedBox.shrink(),
      ),
    );
    final resolver = DefaultUiSurfaceResolver(registry: registry);
    const context = UiContributionContext();
    final resolved = resolver.resolve(
      surfaceId: surfaceId,
      context: context,
    );

    expect(
      dashboardSectionsFromResolvedUiContributions(
        contributions: resolved,
        surfaceId: 'alhambra.dashboard.admin',
        context: context,
        metadataByContributionId: const {
          'finance.cashflow': DashboardSectionMetadata(title: 'Cash flow'),
        },
      ),
      isEmpty,
    );
    expect(
      dashboardSectionsFromResolvedUiContributions(
        contributions: resolved,
        surfaceId: surfaceId,
        context: context,
        metadataByContributionId: const {},
      ),
      isEmpty,
    );

    await registry.dispose();
  });
}
