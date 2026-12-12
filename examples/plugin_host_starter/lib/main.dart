import 'dart:async';
import 'dart:io';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

import 'greeting_plugin.dart';
import 'plugin_navigation_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final pluginManager = PluginManager();
  final plugin = GreetingPlugin();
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
    ],
    compiledPlugins: {GreetingPlugin.pluginId: plugin},
  );

  final startup = await lifecycle.start();
  if (!startup.succeeded) {
    throw StateError('Alhambra host startup failed: ${startup.error}');
  }

  runApp(
    AlhambraPluginHostApp(
      pluginManager: pluginManager,
      lifecycle: lifecycle,
    ),
  );
}

/// Minimal host demonstrating runtime navigation projection and view lookup.
class AlhambraPluginHostApp extends StatefulWidget {
  const AlhambraPluginHostApp({
    required this.pluginManager,
    required this.lifecycle,
    super.key,
  });

  final PluginManager pluginManager;
  final PluginHostLifecycle lifecycle;

  @override
  State<AlhambraPluginHostApp> createState() => _AlhambraPluginHostAppState();
}

class _AlhambraPluginHostAppState extends State<AlhambraPluginHostApp>
    with WidgetsBindingObserver {
  bool _showAdmin = false;
  late PluginNavigationController _navigation;
  BuildContext? _hostBuildContext;

  NavigationContext get _navigationContext =>
      _showAdmin ? NavigationContext.admin : NavigationContext.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _navigation = _createNavigationController();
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

  void _selectShell(int index) {
    final showAdmin = index == 1;
    if (_showAdmin == showAdmin) return;
    setState(() {
      _showAdmin = showAdmin;
      _navigation.dispose();
      _navigation = _createNavigationController();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(widget.lifecycle.shutdown());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _navigation.dispose();
    _hostBuildContext = null;
    unawaited(widget.lifecycle.shutdown());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _navigation,
      builder: (context, _) {
        final shell = ShellConfig(
          title: _showAdmin ? 'Alhambra Admin' : 'Alhambra Home',
          enableSearch: true,
          navigationSections: _navigation.sections,
        );
        final feature = Builder(builder: _navigation.buildSelectedView);

        return MaterialApp(
          title: 'Alhambra Plugin Host Starter',
          home: Builder(
            builder: (hostContext) {
              _hostBuildContext = hostContext;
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
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      primaryContent: feature,
                      secondaryContent: const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'The same plugin view is reusable in Admin.',
                          ),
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
            },
          ),
        );
      },
    );
  }
}
