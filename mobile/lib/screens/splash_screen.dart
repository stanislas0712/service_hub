import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';

/// Écran de démarrage : charge la configuration (URL de l'API persistée)
/// puis vérifie si une session existe déjà, avant de rediriger vers le
/// bon écran (login, accueil client ou accueil prestataire).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  Future<void> _demarrer() async {
    final authProvider = context.read<AuthProvider>();
    await context.read<AppConfig>().load();
    await authProvider.verifierSessionExistante();
    if (!mounted) return;

    if (authProvider.status == AuthStatus.authentifie) {
      final destination = authProvider.utilisateur!.estClient
          ? AppRoutes.clientHome
          : AppRoutes.prestataireHome;
      Navigator.of(context).pushReplacementNamed(destination);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
