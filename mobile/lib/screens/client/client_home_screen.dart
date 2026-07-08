import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../settings/settings_screen.dart';
import 'my_demandes_tab.dart';
import 'services_tab.dart';

/// Coquille de navigation du client : 3 onglets (Services, Mes demandes,
/// Paramètres). Un IndexedStack préserve l'état de chaque onglet lors des
/// changements (pas de rechargement réseau à chaque tap).
class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int _index = 0;

  static const _onglets = [
    ServicesTab(),
    MyDemandesTab(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    return Scaffold(
      body: IndexedStack(index: _index, children: _onglets),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.design_services_outlined),
            selectedIcon: const Icon(Icons.design_services),
            label: s.navServices,
          ),
          NavigationDestination(
            icon: const Icon(Icons.list_alt_outlined),
            selectedIcon: const Icon(Icons.list_alt),
            label: s.navRequests,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
