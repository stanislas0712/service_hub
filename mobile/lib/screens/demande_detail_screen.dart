import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/demande.dart';
import '../providers/auth_provider.dart';
import '../providers/demandes_provider.dart';
import '../services/api_exception.dart';
import '../services/demandes_api.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/status_badge.dart';

/// Écran de détail d'une demande, partagé entre client et prestataire :
/// les informations affichées sont identiques, seules les actions
/// disponibles changent selon le rôle de l'utilisateur connecté.
/// - Client : bouton "Annuler" si statut "nouvelle", bouton "Payer
///   (simulation)" si statut "terminee".
/// - Prestataire : bouton de progression du statut (nouvelle -> en_cours
///   -> terminee), avec confirmation.
class DemandeDetailScreen extends StatefulWidget {
  final int demandeId;
  const DemandeDetailScreen({super.key, required this.demandeId});

  @override
  State<DemandeDetailScreen> createState() => _DemandeDetailScreenState();
}

class _DemandeDetailScreenState extends State<DemandeDetailScreen> {
  Demande? _demande;
  String? _erreur;
  bool _chargement = true;
  bool _actionEnCours = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final demande = await context.read<DemandesApi>().fetchDemande(widget.demandeId);
      if (mounted) setState(() => _demande = demande);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<bool> _demanderConfirmation(String titre, String message) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titre),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Non')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Oui')),
        ],
      ),
    );
    return confirme == true;
  }

  Future<void> _changerStatut(
    DemandeStatut nouveauStatut, {
    required String titreConfirmation,
    required String messageConfirmation,
  }) async {
    final confirme = await _demanderConfirmation(titreConfirmation, messageConfirmation);
    if (!confirme || !mounted) return;

    setState(() => _actionEnCours = true);
    try {
      final demandeMaj = await context.read<DemandesApi>().changerStatut(widget.demandeId, nouveauStatut);
      if (!mounted) return;
      setState(() => _demande = demandeMaj);
      context.read<DemandesProvider>().remplacer(demandeMaj);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _payer() async {
    final confirme = await _demanderConfirmation(
      'Paiement (simulation)',
      'Confirmer le paiement simulé de cette demande ?',
    );
    if (!confirme || !mounted) return;

    setState(() => _actionEnCours = true);
    try {
      await context.read<DemandesApi>().payer(widget.demandeId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Paiement simulé effectué.')));
      }
      await _charger();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la demande')),
      body: _chargement
          ? const LoadingView()
          : _erreur != null
              ? ErrorView(message: _erreur!, onRetry: _charger)
              : _contenu(context, _demande!),
    );
  }

  Widget _contenu(BuildContext context, Demande demande) {
    final utilisateur = context.watch<AuthProvider>().utilisateur;
    final estClient = utilisateur?.estClient ?? false;
    final estPrestataire = utilisateur?.estPrestataire ?? false;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                demande.serviceNom ?? 'Service #${demande.serviceId}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            StatusBadge(statut: demande.statut),
          ],
        ),
        const SizedBox(height: 16),
        _ligneInfo(context, Icons.description_outlined, 'Description', demande.description),
        const SizedBox(height: 12),
        _ligneInfo(context, Icons.location_on_outlined, 'Adresse', demande.adresse),
        if (demande.clientUsername != null) ...[
          const SizedBox(height: 12),
          _ligneInfo(context, Icons.person_outline, 'Client', demande.clientUsername!),
        ],
        if (demande.prestataireUsername != null) ...[
          const SizedBox(height: 12),
          _ligneInfo(context, Icons.engineering_outlined, 'Prestataire', demande.prestataireUsername!),
        ],
        const SizedBox(height: 32),
        if (estClient) ..._actionsClient(demande),
        if (estPrestataire) ..._actionsPrestataire(demande),
      ],
    );
  }

  Widget _ligneInfo(BuildContext context, IconData icone, String label, String valeur) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 20, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              Text(valeur),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _actionsClient(Demande demande) {
    final boutons = <Widget>[];

    if (demande.statut == DemandeStatut.nouvelle) {
      boutons.add(OutlinedButton.icon(
        onPressed: _actionEnCours
            ? null
            : () => _changerStatut(
                  DemandeStatut.annulee,
                  titreConfirmation: 'Annuler la demande',
                  messageConfirmation: 'Voulez-vous vraiment annuler cette demande ?',
                ),
        icon: const Icon(Icons.cancel_outlined),
        label: const Text('Annuler la demande'),
      ));
    }

    if (demande.statut == DemandeStatut.terminee) {
      if (boutons.isNotEmpty) boutons.add(const SizedBox(height: 12));
      boutons.add(FilledButton.icon(
        onPressed: _actionEnCours ? null : _payer,
        icon: const Icon(Icons.payment_outlined),
        label: const Text('Payer (simulation)'),
      ));
    }

    return boutons;
  }

  List<Widget> _actionsPrestataire(Demande demande) {
    final suivant = demande.statut.suivant;
    if (suivant == null) return [];

    return [
      FilledButton.icon(
        onPressed: _actionEnCours
            ? null
            : () => _changerStatut(
                  suivant,
                  titreConfirmation: 'Faire progresser la demande',
                  messageConfirmation: 'Passer le statut de "${demande.statut.libelle}" à "${suivant.libelle}" ?',
                ),
        icon: const Icon(Icons.arrow_forward),
        label: Text('Passer à : ${suivant.libelle}'),
      ),
    ];
  }
}
