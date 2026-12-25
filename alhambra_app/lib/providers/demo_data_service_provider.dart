import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/demo/demo_data_service.dart';

/// Available only after the host bootstraps the demo deployment profile.
final demoDataServiceProvider = Provider<DemoDataService>(
  (ref) => throw StateError(
    'demoDataServiceProvider is available only in the demo profile.',
  ),
);
