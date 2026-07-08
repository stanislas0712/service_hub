import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../settings/settings_screen.dart';
import 'prestataire_demandes_tab.dart';
import 'prestataire_services_tab.dart';

/// Coquille de navigation du prestataire : 3 onglets (Services, Demandes
/// assignées, Paramètres).
class PrestataireHomeScreen extends StatefulWidget {
  const PrestataireHomeScreen({super.key});

  @override
  State<PrestataireHomeScreen> createState() => _PrestataireHomeScreenState();
}

class _PrestataireHomeScreenState extends State<PrestataireHomeScreen> {
  int _index = 0;

  static const _onglets = [
    PrestataireServicesTab(),
    PrestataireDemandesTab(),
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
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment),
            label: s.navMissions,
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
