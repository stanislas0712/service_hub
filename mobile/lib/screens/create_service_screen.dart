import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/service_model.dart';
import '../providers/locale_provider.dart';
import '../providers/services_provider.dart';
import '../services/api_exception.dart';

/// Formulaire d'ajout d'un service, ouvert au client comme au prestataire
/// (un client peut créer le service qu'il recherche s'il n'existe pas
/// encore). Si [onCreated] est fourni, l'appelant décide de la suite
/// (ex. enchaîner directement sur la création d'une demande côté client)
/// plutôt que de simplement revenir en arrière.
class CreateServiceScreen extends StatefulWidget {
  final ValueChanged<ServiceModel>? onCreated;

  const CreateServiceScreen({super.key, this.onCreated});

  @override
  State<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends State<CreateServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _prixCtrl = TextEditingController();
  bool _envoiEnCours = false;
  String? _erreur;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _descriptionCtrl.dispose();
    _prixCtrl.dispose();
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
      final service = await context.read<ServicesProvider>().creerService(
        nom: _nomCtrl.text.trim(),
        description: _descriptionCtrl.text.trim(),
        prixIndicatif: _prixCtrl.text.trim(),
      );
      if (!mounted) return;
      if (widget.onCreated != null) {
        widget.onCreated!(service);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.serviceAdded)));
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return Scaffold(
      appBar: AppBar(title: Text(s.newServiceTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nomCtrl,
                  decoration: InputDecoration(
                    labelText: s.serviceName,
                    prefixIcon: const Icon(Icons.design_services_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? s.requiredField : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionCtrl,
                  decoration: InputDecoration(
                    labelText: s.description,
                    prefixIcon: const Icon(Icons.description_outlined),
                  ),
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? s.requiredField : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _prixCtrl,
                  decoration: InputDecoration(
                    labelText: s.servicePrice,
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return s.requiredField;
                    if (double.tryParse(v.replaceAll(',', '.')) == null) {
                      return s.invalidAmount;
                    }
                    return null;
                  },
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _erreur!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _envoiEnCours ? null : _envoyer,
                  child: _envoiEnCours
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(s.addServiceSubmit),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
