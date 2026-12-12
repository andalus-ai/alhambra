import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../states/project_portfolio_read_providers.dart';

/// Creates an isolated provider container for one authenticated Project
/// read context.
///
/// The host must change [sessionRevision] whenever the principal, tenant or
/// workspace changes. The revision is an opaque lifecycle key, not an identity
/// or authorization value. The host still constructs [context] from trusted
/// authentication state and the adapter must authorize every read.
final class ProjectPortfolioReadHostScope extends StatelessWidget {
  const ProjectPortfolioReadHostScope({
    required this.sessionRevision,
    required this.context,
    required this.child,
    super.key,
  });

  /// Opaque, non-empty host revision that changes with the auth context.
  final String sessionRevision;

  /// Adapter and trusted scope derived from the same authenticated session.
  final ProjectPortfolioReadContext context;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final revision = sessionRevision.trim();
    if (revision.isEmpty) {
      throw ArgumentError.value(
        sessionRevision,
        'sessionRevision',
        'must not be empty',
      );
    }

    return ProviderScope(
      key: ValueKey<String>(revision),
      overrides: [
        projectPortfolioReadContextProvider.overrideWithValue(this.context),
      ],
      child: child,
    );
  }
}
