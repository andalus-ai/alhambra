import 'dart:async';
import 'dart:io';

import 'package:alhambra_data_prefs/alhambra_data_prefs.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:ky_gantt/ky_gantt.dart';

import 'greeting_plugin.dart';
import 'gantt_plugin.dart';
import 'plugin_navigation_controller.dart';
import 'plugin_navigation_location.dart';
import 'plugin_navigation_router_delegate.dart';
import 'plugin_navigation_preference_lifecycle.dart';
import 'plugin_navigation_preference_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final keyValueStore = await SharedPrefsKeyValueStore.create();
  final preferenceStore = VersionedPluginNavigationPreferenceStore(
    KeyValueStorePluginNavigationPreferenceBackend(keyValueStore),
  );

  final pluginManager = PluginManager();
  final plugin = GreetingPlugin();
  final ganttPlugin = GanttPlugin(
    scheduleReader: _ExampleScheduleReader(),
    projects: const [GanttProjectSummary(id: 'project-demo', name: 'Demo Project')],
  );
  final lifecycle = PluginHostLifecycle(
    startupCoordinator: PluginStartupCoordinator(manager: pluginManager),
    shutdownCoordinator: PluginShutdownCoordinator(manager: pluginManager),
    discoveredPlugins: [
      DiscoveredPlugin(
        manifest: const ExtensionManifest(
          id: GreetingPlugin.pluginId,
          name: 'Greeting Plugin',
          version: '1.0.0',
        ),
        directory: Directory('.'),
      ),
      DiscoveredPlugin(
        manifest: const ExtensionManifest(
          id: GanttPlugin.pluginId,
          name: 'Gantt',
          version: '1.0.0',
        ),
        directory: Directory('.'),
      ),
    ],
    compiledPlugins: {
      GreetingPlugin.pluginId: plugin,
      GanttPlugin.pluginId: ganttPlugin,
    },
  );

  final startup = await lifecycle.start();
  if (!startup.succeeded) {
    throw StateError('Alhambra host startup failed: ${startup.error}');
  }

  runApp(
    AlhambraPluginHostApp(
      pluginManager: pluginManager,
      lifecycle: lifecycle,
      preferenceStore: preferenceStore,
    ),
  );
}

/// Minimal host demonstrating runtime navigation projection, Router history
/// and live plugin view lookup.
class AlhambraPluginHostApp extends StatefulWidget {
  const AlhambraPluginHostApp({
    required this.pluginManager,
    required this.lifecycle,
    required this.preferenceStore,
    super.key,
  });

  final PluginManager pluginManager;
  final PluginHostLifecycle lifecycle;
  final PluginNavigationPreferenceStore preferenceStore;

  @override
  State<AlhambraPluginHostApp> createState() => _AlhambraPluginHostAppState();
}

class _AlhambraPluginHostAppState extends State<AlhambraPluginHostApp>
    with WidgetsBindingObserver {
  bool _showAdmin = false;
  late PluginNavigationController _navigation;
  late PluginNavigationRouteInformationParser _routeParser;
  late PluginNavigationRouterDelegate _routerDelegate;
  late PluginNavigationPreferenceLifecycle _preferenceLifecycle;
  BuildContext? _hostBuildContext;

  NavigationContext get _navigationContext =>
      _showAdmin ? NavigationContext.admin : NavigationContext.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _navigation = _createNavigationController();
    _preferenceLifecycle = PluginNavigationPreferenceLifecycle(
      controller: _navigation,
      store: widget.preferenceStore,
      onError: (error, stackTrace) {
        debugPrint('Plugin navigation preference operation failed: $error');
      },
    );
    unawaited(_preferenceLifecycle.restore());
    final initialLocation = const PluginNavigationLocationCodec().tryParse(
      _navigation.currentUri ?? Uri.parse('/'),
    );
    _routeParser = PluginNavigationRouteInformationParser(
      initialLocation: initialLocation,
    );
    _routerDelegate = _createRouterDelegate();
  }

  PluginNavigationController _createNavigationController() =>
      PluginNavigationController(
        runtime: widget.pluginManager.runtime,
        context: _navigationContext,
        buildContext: () {
          final hostContext = _hostBuildContext;
          if (hostContext == null) {
            throw StateError('The host navigation context is not ready.');
          }
          return hostContext;
        },
      );

  PluginNavigationRouterDelegate _createRouterDelegate() =>
      PluginNavigationRouterDelegate(
        controller: _navigation,
        buildShell: _buildShell,
        buildUnavailable: (context, location) => Scaffold(
          appBar: AppBar(title: const Text('Destination unavailable')),
          body: Center(
            child: Text(
              'The plugin destination "${location.contributionId}" is '
              'unavailable in this host context.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

  void _selectShell(int index) {
    final showAdmin = index == 1;
    if (_showAdmin == showAdmin) return;
    final previous = _navigation;
    setState(() {
      _showAdmin = showAdmin;
      _navigation = _createNavigationController();
      _routerDelegate.updateController(_navigation);
      _preferenceLifecycle.updateController(_navigation);
      unawaited(_preferenceLifecycle.restore());
    });
    previous.dispose();
  }

  Widget _buildShell(BuildContext context) {
    _hostBuildContext = context;
    final shell = ShellConfig(
      title: _showAdmin ? 'Alhambra Admin' : 'Alhambra Home',
      enableSearch: true,
      navigationSections: _navigation.sections,
    );
    final feature = Builder(builder: _navigation.buildSelectedView);

    return Scaffold(
      body: _showAdmin
          ? AdminShell(
              config: AdminShellConfig(
                shell: shell,
                overview: feature,
                moduleAdministration: const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Plugin host: Greeting Plugin is active'),
                  ),
                ),
              ),
              navigationService: _navigation,
            )
          : HomeShell(
              config: HomeShellConfig(
                shell: shell,
                welcome: const Text(
                  'Welcome to the Alhambra plugin host',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                primaryContent: feature,
                secondaryContent: const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('The same plugin view is reusable in Admin.'),
                  ),
                ),
              ),
              navigationService: _navigation,
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _showAdmin ? 1 : 0,
        onDestinationSelected: _selectShell,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings),
            label: 'Admin',
          ),
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_preferenceLifecycle.persist());
    }
    if (state == AppLifecycleState.detached) {
      unawaited(widget.lifecycle.shutdown());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _routerDelegate.dispose();
    unawaited(_preferenceLifecycle.dispose());
    _navigation.dispose();
    _hostBuildContext = null;
    unawaited(widget.lifecycle.shutdown());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Alhambra Plugin Host Starter',
      routeInformationParser: _routeParser,
      routerDelegate: _routerDelegate,
    );
  }
}


/// Deterministic sample data only; a real host replaces this with its
/// authenticated project/schedule adapter.
class _ExampleScheduleReader implements GanttScheduleReader {
  @override
  Future<List<GanttTask>> readTasks({String? projectId}) async {
    final tasks = [
      GanttTask(
        id: 'task-discovery',
        title: 'Requirements and discovery',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 4),
        progress: 1,
        projectId: 'project-demo',
        revision: 'demo-r1',
      ),
      GanttTask(
        id: 'task-implementation',
        title: 'Implementation',
        startDate: DateTime(2026, 12, 5),
        endDate: DateTime(2026, 12, 15),
        progress: 0.45,
        dependsOn: 'task-discovery',
        projectId: 'project-demo',
        revision: 'demo-r1',
      ),
      GanttTask(
        id: 'task-validation',
        title: 'Validation and handover',
        startDate: DateTime(2026, 12, 16),
        endDate: DateTime(2026, 12, 19),
        progress: 0,
        dependsOn: 'task-implementation',
        projectId: 'project-demo',
        revision: 'demo-r1',
      ),
    ];
    return tasks
        .where((task) => projectId == null || task.projectId == projectId)
        .toList(growable: false);
  }
}
