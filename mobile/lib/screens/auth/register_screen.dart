import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes.dart';

/// Écran d'inscription : nom d'utilisateur, téléphone, mot de passe et
/// choix du rôle (client ou prestataire), avec validation des champs.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _telephoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _role = 'client';

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _telephoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sInscrire() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;

    final inscrit = await authProvider.inscrire(
      username: username,
      telephone: _telephoneCtrl.text.trim(),
      password: password,
      role: _role,
    );
    if (!mounted || !inscrit) return;

    // Le compte est créé : on connecte directement l'utilisateur avec les
    // identifiants qu'il vient de saisir, pour lui éviter un aller-retour
    // par l'écran de connexion.
    final connecte = await authProvider.connecter(username: username, password: password);
    if (!mounted || !connecte) return;

    final destination = authProvider.utilisateur!.estClient
        ? AppRoutes.clientHome
        : AppRoutes.prestataireHome;
    Navigator.of(context).pushNamedAndRemoveUntil(destination, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: "Nom d'utilisateur",
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telephoneCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mot de passe',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  obscureText: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Ce champ est requis';
                    if (v.length < 6) return 'Minimum 6 caractères';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Text('Rôle', style: Theme.of(context).textTheme.labelLarge),
                RadioGroup<String>(
                  groupValue: _role,
                  onChanged: (v) => setState(() => _role = v!),
                  child: const Column(
                    children: [
                      RadioListTile<String>(
                        title: Text('Client'),
                        subtitle: Text('Je souhaite demander des services'),
                        value: 'client',
                      ),
                      RadioListTile<String>(
                        title: Text('Prestataire'),
                        subtitle: Text('Je souhaite réaliser des services'),
                        value: 'prestataire',
                      ),
                    ],
                  ),
                ),
                if (authProvider.erreur != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    authProvider.erreur!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: authProvider.chargement ? null : _sInscrire,
                  child: authProvider.chargement
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("S'inscrire"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
