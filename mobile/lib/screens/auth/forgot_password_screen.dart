import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';

/// Réinitialisation du mot de passe via nom d'utilisateur + téléphone
/// (pas de SMS/OTP réel dans le périmètre du test : le téléphone sert de
/// vérification d'identité, voir ForgotPasswordSerializer côté backend).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _telephoneCtrl = TextEditingController();
  final _nouveauCtrl = TextEditingController();
  final _confirmationCtrl = TextEditingController();

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _telephoneCtrl.dispose();
    _nouveauCtrl.dispose();
    _confirmationCtrl.dispose();
    super.dispose();
  }

  Future<void> _reinitialiser() async {
    if (!_formKey.currentState!.validate()) return;
    final s = context.read<LocaleProvider>().s;

    final authProvider = context.read<AuthProvider>();
    final ok = await authProvider.motDePasseOublie(
      username: _usernameCtrl.text.trim(),
      telephone: _telephoneCtrl.text.trim(),
      nouveauMotDePasse: _nouveauCtrl.text,
    );
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.passwordResetSuccess)));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final s = context.watch<LocaleProvider>().s;

    return Scaffold(
      appBar: AppBar(title: Text(s.forgotPasswordTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.forgotPasswordHelper,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: InputDecoration(
                    labelText: s.username,
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? s.requiredField : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telephoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: s.telephone,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? s.requiredField : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nouveauCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: s.newPassword,
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return s.requiredField;
                    if (v.length < 8) return s.passwordMinLength;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmationCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: s.confirmNewPassword,
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return s.requiredField;
                    if (v != _nouveauCtrl.text) return s.passwordsDontMatch;
                    return null;
                  },
                ),
                if (authProvider.erreur != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    authProvider.erreur!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: authProvider.chargement ? null : _reinitialiser,
                  child: authProvider.chargement
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(s.resetPassword),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
