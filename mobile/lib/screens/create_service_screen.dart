import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/service_model.dart';
import '../providers/locale_provider.dart';
import '../providers/services_provider.dart';
import '../services/api_exception.dart';

/// Formulaire d'ajout ou de modification d'un service, ouvert au client
/// comme au prestataire (un client peut créer le service qu'il recherche
/// s'il n'existe pas encore ; seul le prestataire peut modifier un service
/// déjà enregistré, voir [service]). Si [onCreated] est fourni, l'appelant
/// décide de la suite (ex. enchaîner directement sur la création d'une
/// demande côté client) plutôt que de simplement revenir en arrière.
class CreateServiceScreen extends StatefulWidget {
  final ValueChanged<ServiceModel>? onCreated;
  final ServiceModel? service;

  const CreateServiceScreen({super.key, this.onCreated, this.service});

  @override
  State<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends State<CreateServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nomCtrl = TextEditingController(text: widget.service?.nom);
  late final _descriptionCtrl = TextEditingController(
    text: widget.service?.description,
  );
  late final _prixCtrl = TextEditingController(
    text: widget.service?.prixIndicatif,
  );
  bool _envoiEnCours = false;
  String? _erreur;

  bool get _modeEdition => widget.service != null;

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
      final provider = context.read<ServicesProvider>();
      final service = _modeEdition
          ? await provider.modifierService(
              id: widget.service!.id,
              nom: _nomCtrl.text.trim(),
              description: _descriptionCtrl.text.trim(),
              prixIndicatif: _prixCtrl.text.trim(),
            )
          : await provider.creerService(
              nom: _nomCtrl.text.trim(),
              description: _descriptionCtrl.text.trim(),
              prixIndicatif: _prixCtrl.text.trim(),
            );
      if (!mounted) return;
      if (widget.onCreated != null) {
        widget.onCreated!(service);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_modeEdition ? s.serviceUpdated : s.serviceAdded),
          ),
        );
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
      appBar: AppBar(
        title: Text(_modeEdition ? s.editServiceTitle : s.newServiceTitle),
      ),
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
                      : Text(
                          _modeEdition
                              ? s.editServiceSubmit
                              : s.addServiceSubmit,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
