import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service_model.dart';
import '../../providers/demandes_provider.dart';
import '../../services/api_exception.dart';
import '../../services/demandes_api.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demande envoyée avec succès.')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle demande')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: ListTile(
                    title: Text(widget.service.nom, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(widget.service.description),
                    trailing: Text('${widget.service.prixIndicatif} €'),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _descriptionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description de la demande',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ce champ est requis' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _adresseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Adresse',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ce champ est requis' : null,
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 16),
                  Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error), textAlign: TextAlign.center),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _envoiEnCours ? null : _envoyer,
                  child: _envoiEnCours
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Envoyer la demande'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
