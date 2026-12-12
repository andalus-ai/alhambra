/// Public API for Alhambra Project Management capabilities.
///
/// This barrel intentionally exports the reusable domain and policy models,
/// not screens, demo repositories, app routes or UI-specific projections.
library;

export 'package:ky_project_core/ky_project_core.dart';
export 'project/models/project_custom_attribute.dart';
export 'project/models/project_custom_attribute_value.dart';
export 'project/models/project_domain_pack.dart';
export 'project/models/project_finance_ledger.dart';
export 'project/models/project_form_focus.dart';
export 'project/models/project_portfolio_record.dart';

export 'project/ports/project_snapshot_store.dart';
export 'project/ports/project_portfolio_read_port.dart';
