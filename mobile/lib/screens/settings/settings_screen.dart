import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../l10n/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routes.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/segmented_selector.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

/// Écran Paramètres : profil (modifier/supprimer), sécurité (mot de
/// passe), apparence (thème, langue), section Avancé (URL de l'API) et
/// déconnexion.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: context.read<AppConfig>().apiUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _enregistrerUrl() async {
    final s = context.read<LocaleProvider>().s;
    final url = _urlCtrl.text.trim();
    if (url.isEmpty ||
        !(url.startsWith('http://') || url.startsWith('https://'))) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.apiUrlInvalid)));
      return;
    }
    await context.read<AppConfig>().setApiUrl(url);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.apiUrlSaved)));
  }

  Future<void> _reinitialiserUrl() async {
    final config = context.read<AppConfig>();
    await config.resetToDefault();
    _urlCtrl.text = config.apiUrl;
  }

  Future<void> _seDeconnecter(BuildContext context) async {
    final s = context.read<LocaleProvider>().s;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.logoutDialogTitle),
        content: Text(s.logoutDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.logout),
          ),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    await context.read<AuthProvider>().deconnecter();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  Future<void> _supprimerCompte(BuildContext context) async {
    final s = context.read<LocaleProvider>().s;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.deleteAccountDialogTitle),
        content: Text(s.deleteAccountDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    final authProvider = context.read<AuthProvider>();
    final ok = await authProvider.supprimerCompte();
    if (!context.mounted) return;

    if (ok) {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    } else if (authProvider.erreur != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authProvider.erreur!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final utilisateur = authProvider.utilisateur;
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final s = localeProvider.s;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (authProvider.horsLigne)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: OfflineBanner(
                  depuis: null,
                  fr: localeProvider.locale.name == 'fr',
                  label: s.offlineSessionCached,
                ),
              ),
            ),
          if (utilisateur != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                border: Border.all(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: scheme.primary,
                    child: Text(
                      utilisateur.username.isNotEmpty
                          ? utilisateur.username[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        utilisateur.username,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        utilisateur.estClient
                            ? s.roleClient
                            : s.rolePrestataire,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          Text(s.profile, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(s.editProfile),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(s.security, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(s.changePassword),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(s.appearance, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 10),
          Text(s.theme, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          SegmentedSelector<ThemeMode>(
            valeur: themeProvider.mode,
            onChanged: themeProvider.changer,
            options: [
              SegmentedOption(
                value: ThemeMode.light,
                label: s.themeLight,
                icon: Icons.light_mode_outlined,
              ),
              SegmentedOption(
                value: ThemeMode.dark,
                label: s.themeDark,
                icon: Icons.dark_mode_outlined,
              ),
              SegmentedOption(
                value: ThemeMode.system,
                label: s.themeSystem,
                icon: Icons.brightness_auto_outlined,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(s.language, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          SegmentedSelector<AppLocale>(
            valeur: localeProvider.locale,
            onChanged: localeProvider.changer,
            options: const [
              SegmentedOption(value: AppLocale.fr, label: 'Français'),
              SegmentedOption(value: AppLocale.en, label: 'English'),
            ],
          ),
          const SizedBox(height: 22),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                leading: const Icon(Icons.tune),
                title: Text(s.advanced),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  TextField(
                    controller: _urlCtrl,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: s.apiUrl,
                      prefixIcon: const Icon(Icons.link),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _enregistrerUrl,
                          child: Text(s.save),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _reinitialiserUrl,
                          child: Text(s.reset),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(s.account, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(s.logout),
                  onTap: () => _seDeconnecter(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: scheme.error),
                  title: Text(
                    s.deleteAccount,
                    style: TextStyle(color: scheme.error),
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
