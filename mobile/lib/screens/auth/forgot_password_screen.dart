import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';

const _dureeAvantRenvoi = 60;

/// Réinitialisation du mot de passe en deux étapes : (1) nom
/// d'utilisateur + téléphone -> envoi d'un code par SMS (simulé côté
/// backend, voir authentication/sms.py), (2) code + nouveau mot de passe.
/// Le téléphone seul ne suffit jamais à réinitialiser : il faut prouver
/// qu'on a bien reçu le code. Un renvoi est possible après 60 secondes.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKeyEtape1 = GlobalKey<FormState>();
  final _formKeyEtape2 = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _telephoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _nouveauCtrl = TextEditingController();
  final _confirmationCtrl = TextEditingController();

  bool _codeEnvoye = false;
  int _secondesAvantRenvoi = 0;
  Timer? _minuteur;

  @override
  void dispose() {
    _minuteur?.cancel();
    _usernameCtrl.dispose();
    _telephoneCtrl.dispose();
    _codeCtrl.dispose();
    _nouveauCtrl.dispose();
    _confirmationCtrl.dispose();
    super.dispose();
  }

  void _demarrerDecompte() {
    _minuteur?.cancel();
    setState(() => _secondesAvantRenvoi = _dureeAvantRenvoi);
    _minuteur = Timer.periodic(const Duration(seconds: 1), (minuteur) {
      if (!mounted) {
        minuteur.cancel();
        return;
      }
      if (_secondesAvantRenvoi <= 1) {
        minuteur.cancel();
        setState(() => _secondesAvantRenvoi = 0);
      } else {
        setState(() => _secondesAvantRenvoi -= 1);
      }
    });
  }

  Future<void> _demanderCode() async {
    if (!_formKeyEtape1.currentState!.validate()) return;
    await _envoyerCode();
  }

  Future<void> _renvoyerCode() async {
    if (_secondesAvantRenvoi > 0) return;
    await _envoyerCode();
  }

  Future<void> _envoyerCode() async {
    final authProvider = context.read<AuthProvider>();
    final s = context.read<LocaleProvider>().s;
    final ok = await authProvider.demanderCodeReinitialisation(
      username: _usernameCtrl.text.trim(),
      telephone: _telephoneCtrl.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _codeEnvoye = true);
      _demarrerDecompte();
      final codeDemo = authProvider.codeDemo;
      if (codeDemo != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.demoCodeSnackbar(codeDemo))));
      }
    }
  }

  Future<void> _confirmer() async {
    if (!_formKeyEtape2.currentState!.validate()) return;
    final s = context.read<LocaleProvider>().s;

    final authProvider = context.read<AuthProvider>();
    final ok = await authProvider.confirmerReinitialisation(
      username: _usernameCtrl.text.trim(),
      code: _codeCtrl.text.trim(),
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
          child: _codeEnvoye
              ? _formulaireEtape2(authProvider, s)
              : _formulaireEtape1(authProvider, s),
        ),
      ),
    );
  }

  Widget _formulaireEtape1(AuthProvider authProvider, dynamic s) {
    return Form(
      key: _formKeyEtape1,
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
          if (authProvider.erreur != null) ...[
            const SizedBox(height: 16),
            Text(
              authProvider.erreur!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: authProvider.chargement ? null : _demanderCode,
            child: authProvider.chargement
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(s.sendResetCode),
          ),
        ],
      ),
    );
  }

  Widget _formulaireEtape2(AuthProvider authProvider, dynamic s) {
    return Form(
      key: _formKeyEtape2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.resetCodeSentHelper,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _codeCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: s.resetCode,
              prefixIcon: const Icon(Icons.pin_outlined),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? s.requiredField : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: (_secondesAvantRenvoi > 0 || authProvider.chargement)
                  ? null
                  : _renvoyerCode,
              child: Text(
                _secondesAvantRenvoi > 0
                    ? s.resendCodeIn(_secondesAvantRenvoi)
                    : s.resendCode,
              ),
            ),
          ),
          const SizedBox(height: 4),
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
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: authProvider.chargement ? null : _confirmer,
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
          const SizedBox(height: 12),
          TextButton(
            onPressed: authProvider.chargement
                ? null
                : () => setState(() => _codeEnvoye = false),
            child: Text(s.back),
          ),
        ],
      ),
    );
  }
}
