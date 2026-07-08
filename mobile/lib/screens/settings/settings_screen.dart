import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routes.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

/// Écran Paramètres : profil (modifier/supprimer), sécurité (mot de
/// passe), apparence (thème) et déconnexion.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _seDeconnecter(BuildContext context) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Déconnexion')),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    await context.read<AuthProvider>().deconnecter();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  Future<void> _supprimerCompte(BuildContext context) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer mon compte'),
        content: const Text(
          'Cette action est irréversible : toutes vos données seront supprimées. Continuer ?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    final authProvider = context.read<AuthProvider>();
    final ok = await authProvider.supprimerCompte();
    if (!context.mounted) return;

    if (ok) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    } else if (authProvider.erreur != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(authProvider.erreur!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = context.watch<AuthProvider>().utilisateur;
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Profil', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                if (utilisateur != null)
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: Text(utilisateur.username),
                    subtitle: Text('${utilisateur.telephone} · ${utilisateur.role}'),
                  ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Modifier le profil'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Sécurité', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Changer le mot de passe'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Apparence', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: themeProvider.mode,
              onChanged: (mode) => themeProvider.changer(mode!),
              child: const Column(
                children: [
                  RadioListTile<ThemeMode>(title: Text('Clair'), value: ThemeMode.light),
                  RadioListTile<ThemeMode>(title: Text('Sombre'), value: ThemeMode.dark),
                  RadioListTile<ThemeMode>(title: Text('Système'), value: ThemeMode.system),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Compte', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Se déconnecter'),
                  onTap: () => _seDeconnecter(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  title: Text(
                    'Supprimer mon compte',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  onTap: () => _supprimerCompte(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
