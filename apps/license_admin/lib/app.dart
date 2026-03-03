import 'package:flutter/material.dart';

import 'core/state/app_controller.dart';
import 'features/create_license/create_license_screen.dart';
import 'features/key_management/key_management_screen.dart';
import 'features/verify_license/verify_license_screen.dart';

class LicenseAdminApp extends StatefulWidget {
  const LicenseAdminApp({super.key});

  @override
  State<LicenseAdminApp> createState() => _LicenseAdminAppState();
}

class _LicenseAdminAppState extends State<LicenseAdminApp> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppController()..initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Olymp License Admin',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF245B4A)),
        useMaterial3: true,
      ),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return LicenseAdminShell(controller: _controller);
        },
      ),
    );
  }
}

class LicenseAdminShell extends StatelessWidget {
  const LicenseAdminShell({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = <Widget>[
      KeyManagementScreen(controller: controller),
      CreateLicenseScreen(controller: controller),
      VerifyLicenseScreen(controller: controller),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Olymp License Generator')),
      body: Row(
        children: <Widget>[
          NavigationRail(
            selectedIndex: controller.selectedScreenIndex,
            onDestinationSelected: controller.selectScreen,
            labelType: NavigationRailLabelType.all,
            destinations: const <NavigationRailDestination>[
              NavigationRailDestination(
                icon: Icon(Icons.key_outlined),
                selectedIcon: Icon(Icons.key),
                label: Text('Keys'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.edit_note_outlined),
                selectedIcon: Icon(Icons.edit_note),
                label: Text('Create'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.verified_outlined),
                selectedIcon: Icon(Icons.verified),
                label: Text('Verify'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: controller.isLoading
                ? const Center(child: CircularProgressIndicator())
                : screens[controller.selectedScreenIndex],
          ),
        ],
      ),
    );
  }
}
