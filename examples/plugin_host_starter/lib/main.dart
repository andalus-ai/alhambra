import 'dart:async';
import 'dart:io';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

import 'greeting_plugin.dart';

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

/// Minimal host proving one runtime-resolved feature can appear in both
/// reusable shell presets. Feature modules never import or depend on shells.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    unawaited(widget.lifecycle.shutdown());
    super.dispose();
  }

  Widget _resolvedGreetingView(BuildContext context) {
    final resolved = widget.pluginManager.runtime.shellRegionResolver.resolve(
      ShellRegions.primarySidebar,
    );
    ShellRegionContribution? contribution;
    for (final item in resolved.contributions) {
      if (item.targetViewId == 'example.greeting.welcome') {
        contribution = item;
        break;
      }
    }
    if (!resolved.visible || contribution == null) {
      return const Center(child: Text('No plugin view contributed.'));
    }

    final view = widget.pluginManager.runtime.views.get(
      contribution.targetViewId!,
    );
    if (view == null) {
      return const Center(child: Text('The contributed view is unavailable.'));
    }
    return view.builder(context);
  }

  @override
  Widget build(BuildContext context) {
    final shell = ShellConfig(
      title: _showAdmin ? 'Alhambra Admin' : 'Alhambra Home',
      enableSearch: true,
    );
    final feature = Builder(builder: _resolvedGreetingView);

    return MaterialApp(
      title: 'Alhambra Plugin Host Starter',
      home: Scaffold(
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
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _showAdmin ? 1 : 0,
          onDestinationSelected: (index) {
            setState(() => _showAdmin = index == 1);
          },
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
      ),
    );
  }
}
