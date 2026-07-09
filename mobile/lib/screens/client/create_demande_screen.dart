import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service_model.dart';
import '../../providers/demandes_provider.dart';
import '../../providers/locale_provider.dart';
import '../../services/api_exception.dart';
import '../../services/demandes_api.dart';
import '../../theme/service_icons.dart';

/// Écran de création d'une demande. Le service est déjà pré-sélectionné
/// (l'utilisateur arrive ici depuis une carte du catalogue) ; seuls la
/// description et l'adresse restent à saisir, avec validation.
class CreateDemandeScreen extends StatefulWidget {
  final ServiceModel service;
  const CreateDemandeScreen({super.key, required this.service});

  @override
  State<CreateDemandeScreen> createState() => _CreateDemandeScreenState();
}

class _CreateDemandeScreenState extends State<CreateDemandeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  bool _envoiEnCours = false;
  String? _erreur;

  @override
  void dispose() {
    _descriptionCtrl.dispose();
    _adresseCtrl.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_formKey.currentState!.validate()) return;
    final s = context.read<LocaleProvider>().s;
    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    try {
      await context.read<DemandesApi>().creerDemande(
        serviceId: widget.service.id,
        description: _descriptionCtrl.text.trim(),
        adresse: _adresseCtrl.text.trim(),
      );
      if (!mounted) return;
      // La liste "Mes demandes" doit refléter la nouvelle demande au retour.
      unawaited(context.read<DemandesProvider>().rafraichir());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.requestSentSuccess)));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.createRequestTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        iconForServiceName(widget.service.nom),
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.service.nom,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            Text(
                              widget.service.description,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${widget.service.prixIndicatif} FCFA',
                        style: TextStyle(color: scheme.onPrimaryContainer),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _descriptionCtrl,
                  decoration: InputDecoration(
                    labelText: s.description,
                    hintText: s.descriptionHint,
                    prefixIcon: const Icon(Icons.description_outlined),
                  ),
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? s.requiredField : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _adresseCtrl,
                  decoration: InputDecoration(
                    labelText: s.address,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? s.requiredField : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.createRequestHelper,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _erreur!,
                    style: TextStyle(color: scheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _envoiEnCours ? null : _envoyer,
                  child: _envoiEnCours
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimary,
                          ),
                        )
                      : Text(s.createRequestSubmit),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
