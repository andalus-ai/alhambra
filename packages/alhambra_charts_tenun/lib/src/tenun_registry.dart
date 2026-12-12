import 'package:tenun/tenun.dart';

/// Registers the Apache/free-tier standard chart bundle.
///
/// Call once from the host application's startup, before creating chart
/// widgets. Registration is intentionally not performed during plugin
/// activation because Tenun's registry is process-global and is not owned by
/// an individual Alhambra plugin lifecycle.
bool _coreChartsRegistered = false;

void registerAlhambraTenunCoreCharts() {
  if (_coreChartsRegistered) {
    return;
  }
  coreChartsBundle.register();
  _coreChartsRegistered = true;
}
