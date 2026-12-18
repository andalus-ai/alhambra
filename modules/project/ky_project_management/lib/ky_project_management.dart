/// Public API for Alhambra Project Management capabilities.
///
/// This barrel exports reusable domain contracts and the host-composed
/// portfolio read boundary, not legacy routes, demo repositories or screens.
library;

export 'package:ky_project_core/ky_project_core.dart';
export 'project/models/project_custom_attribute.dart';
export 'project/models/project_custom_attribute_value.dart';
export 'project/models/project_domain_pack.dart';
export 'project/models/project_finance_ledger.dart';
export 'project/models/project_form_focus.dart';
export 'project/models/project_portfolio_record.dart';

export 'project/ports/project_snapshot_store.dart';
export 'project/ports/project_snapshot_migration.dart';
export 'project/states/project_snapshot_storage_providers.dart';
export 'project/services/project_portfolio_legacy_storage_context.dart';
export 'project/ports/project_portfolio_read_port.dart';
export 'project/states/project_portfolio_read_providers.dart'
    show
        ProjectPortfolioReadContext,
        projectPortfolioReadContextProvider,
        projectPortfolioReadPortProvider,
        projectPortfolioReadScopeProvider,
        projectPortfolioReadSessionProvider,
        projectPortfolioRecordsProvider,
        projectPortfolioRecordProvider;
export 'project/widgets/project_portfolio_read_host_scope.dart';

export 'project/screens/project_portfolio_read_screen.dart';
export 'project/ports/project_portfolio_page_read_port.dart';
