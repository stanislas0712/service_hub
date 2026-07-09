import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/demande.dart';
import '../providers/auth_provider.dart';
import '../providers/demandes_provider.dart';
import '../providers/locale_provider.dart';
import '../services/api_exception.dart';
import '../services/demandes_api.dart';
import '../theme/format_utils.dart';
import '../theme/service_icons.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/status_badge.dart';
import 'payment_screen.dart';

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
      final demande = await context.read<DemandesApi>().fetchDemande(
        widget.demandeId,
      );
      if (mounted) setState(() => _demande = demande);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<bool> _demanderConfirmation({
    required String titre,
    required String message,
    required bool danger,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final s = context.read<LocaleProvider>().s;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: danger
                      ? scheme.errorContainer
                      : scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  danger ? Icons.warning_amber_rounded : Icons.help_outline,
                  color: danger ? scheme.error : scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                titre,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(s.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: danger
                          ? FilledButton.styleFrom(
                              backgroundColor: scheme.error,
                              foregroundColor: scheme.onError,
                            )
                          : null,
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(s.confirm),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return confirme == true;
  }

  Future<void> _changerStatut(
    DemandeStatut nouveauStatut, {
    required String titreConfirmation,
    required String messageConfirmation,
  }) async {
    final confirme = await _demanderConfirmation(
      titre: titreConfirmation,
      message: messageConfirmation,
      danger: false,
    );
    if (!confirme || !mounted) return;

    setState(() => _actionEnCours = true);
    try {
      final demandeMaj = await context.read<DemandesApi>().changerStatut(
        widget.demandeId,
        nouveauStatut,
      );
      if (!mounted) return;
      setState(() => _demande = demandeMaj);
      context.read<DemandesProvider>().remplacer(demandeMaj);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _annuler() async {
    final s = context.read<LocaleProvider>().s;
    final confirme = await _demanderConfirmation(
      titre: s.cancelRequestDialogTitle,
      message: s.cancelRequestDialogBody,
      danger: true,
    );
    if (!confirme || !mounted) return;

    setState(() => _actionEnCours = true);
    try {
      final demandeMaj = await context.read<DemandesApi>().changerStatut(
        widget.demandeId,
        DemandeStatut.annulee,
      );
      if (!mounted) return;
      setState(() => _demande = demandeMaj);
      context.read<DemandesProvider>().remplacer(demandeMaj);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _ouvrirPaiement(Demande demande) async {
    final s = context.read<LocaleProvider>().s;
    final nom = demande.serviceNom ?? 'Service #${demande.serviceId}';
    final succes = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          demandeId: widget.demandeId,
          serviceNom: nom,
          montant: demande.servicePrix,
        ),
      ),
    );
    if (succes == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.paySuccess)));
      await _charger();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _demande == null
              ? s.requestDetailTitle
              : '${s.requestDetailTitle} #${_demande!.id}',
        ),
      ),
      body: _chargement
          ? const LoadingView()
          : _erreur != null
          ? ErrorView(message: _erreur!, onRetry: _charger)
          : _contenu(context, _demande!),
    );
  }

  Widget _contenu(BuildContext context, Demande demande) {
    final utilisateur = context.watch<AuthProvider>().utilisateur;
    final s = context.watch<LocaleProvider>().s;
    final fr = context.watch<LocaleProvider>().locale.name == 'fr';
    final scheme = Theme.of(context).colorScheme;
    final estClient = utilisateur?.estClient ?? false;
    final estPrestataire = utilisateur?.estPrestataire ?? false;
    final nom = demande.serviceNom ?? 'Service #${demande.serviceId}';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      iconForServiceName(nom),
                      color: scheme.onPrimaryContainer,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nom,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            StatusBadge(statut: demande.statut),
                            if (demande.paye) ...[
                              const SizedBox(width: 8),
                              _badgePaye(scheme, s),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _ligneInfo(
                      scheme,
                      Icons.description_outlined,
                      s.detailDescription,
                      demande.description,
                      avecBordure: true,
                    ),
                    _ligneInfo(
                      scheme,
                      Icons.place_outlined,
                      s.detailAddress,
                      demande.adresse,
                      avecBordure: true,
                    ),
                    if (demande.dateCreation != null)
                      _ligneInfo(
                        scheme,
                        Icons.event_outlined,
                        s.history,
                        formatDate(demande.dateCreation!, fr: fr),
                        avecBordure:
                            demande.clientUsername != null ||
                            demande.prestataireUsername != null,
                      ),
                    if (estPrestataire && demande.clientUsername != null)
                      _ligneInfo(
                        scheme,
                        Icons.account_circle_outlined,
                        s.detailClient,
                        demande.clientUsername!,
                        avecBordure: false,
                      ),
                    if (estClient && demande.prestataireUsername != null)
                      _ligneInfo(
                        scheme,
                        Icons.engineering_outlined,
                        s.detailProvider,
                        demande.prestataireUsername!,
                        avecBordure: false,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  s.history.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ..._construireHistorique(context, demande),
            ],
          ),
        ),
        if (estClient) ..._actionsClient(context, demande),
        if (estPrestataire) ..._actionsPrestataire(context, demande),
      ],
    );
  }

  Widget _badgePaye(ColorScheme scheme, Strings s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, size: 13, color: scheme.onPrimaryContainer),
          const SizedBox(width: 4),
          Text(
            s.paidLabel,
            style: TextStyle(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligneInfo(
    ColorScheme scheme,
    IconData icone,
    String label,
    String valeur, {
    required bool avecBordure,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: avecBordure
            ? Border(bottom: BorderSide(color: scheme.outlineVariant))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(valeur, style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _construireHistorique(BuildContext context, Demande demande) {
    final s = context.read<LocaleProvider>().s;
    final fr = context.read<LocaleProvider>().locale.name == 'fr';
    final scheme = Theme.of(context).colorScheme;
    final dateCreation = demande.dateCreation != null
        ? formatDate(demande.dateCreation!, fr: fr)
        : '';

    final fait = (
      fond: scheme.primary,
      icone: Icons.check,
      texte: scheme.onSurface,
    );
    final enCours = (
      fond: scheme.primary,
      icone: Icons.sync,
      texte: scheme.onSurface,
    );
    final annule = (
      fond: scheme.error,
      icone: Icons.close,
      texte: scheme.error,
    );

    final etapes =
        <
          ({String label, String date, Color fond, IconData icone, Color texte})
        >[];
    switch (demande.statut) {
      case DemandeStatut.nouvelle:
        etapes.add((
          label: s.historyCreated,
          date: dateCreation,
          fond: enCours.fond,
          icone: enCours.icone,
          texte: enCours.texte,
        ));
      case DemandeStatut.enCours:
        etapes.add((
          label: s.historyCreated,
          date: dateCreation,
          fond: fait.fond,
          icone: fait.icone,
          texte: fait.texte,
        ));
        etapes.add((
          label: s.historyInProgress,
          date: '',
          fond: enCours.fond,
          icone: enCours.icone,
          texte: enCours.texte,
        ));
      case DemandeStatut.terminee:
        etapes.add((
          label: s.historyCreated,
          date: dateCreation,
          fond: fait.fond,
          icone: fait.icone,
          texte: fait.texte,
        ));
        etapes.add((
          label: s.historyInProgress,
          date: '',
          fond: fait.fond,
          icone: fait.icone,
          texte: fait.texte,
        ));
        etapes.add((
          label: s.historyDone,
          date: '',
          fond: fait.fond,
          icone: fait.icone,
          texte: fait.texte,
        ));
      case DemandeStatut.annulee:
        etapes.add((
          label: s.historyCreated,
          date: dateCreation,
          fond: fait.fond,
          icone: fait.icone,
          texte: fait.texte,
        ));
        etapes.add((
          label: s.historyCancelled,
          date: '',
          fond: annule.fond,
          icone: annule.icone,
          texte: annule.texte,
        ));
    }

    return List.generate(etapes.length, (i) {
      final etape = etapes[i];
      final dernier = i == etapes.length - 1;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: etape.fond,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(etape.icone, size: 16, color: Colors.white),
                  ),
                  if (!dernier)
                    Expanded(
                      child: Container(width: 2, color: scheme.outlineVariant),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        etape.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: etape.texte,
                        ),
                      ),
                      if (etape.date.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          etape.date,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  List<Widget> _actionsClient(BuildContext context, Demande demande) {
    final s = context.watch<LocaleProvider>().s;
    final scheme = Theme.of(context).colorScheme;

    if (demande.statut == DemandeStatut.nouvelle) {
      return [
        _barreAction(
          OutlinedButton.icon(
            onPressed: _actionEnCours ? null : _annuler,
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error),
            ),
            icon: const Icon(Icons.cancel_outlined),
            label: Text(s.cancelRequest),
          ),
        ),
      ];
    }
    if (demande.statut == DemandeStatut.terminee && !demande.paye) {
      return [
        _barreAction(
          FilledButton.icon(
            onPressed: _actionEnCours ? null : () => _ouvrirPaiement(demande),
            icon: const Icon(Icons.payment_outlined),
            label: Text(s.payNow),
          ),
        ),
      ];
    }
    return [];
  }

  List<Widget> _actionsPrestataire(BuildContext context, Demande demande) {
    final s = context.watch<LocaleProvider>().s;
    final suivant = demande.statut.suivant;
    if (suivant == null) return [];

    return [
      _barreAction(
        FilledButton.icon(
          onPressed: _actionEnCours
              ? null
              : () => _changerStatut(
                  suivant,
                  titreConfirmation: s.progressDialogTitle,
                  messageConfirmation: s.progressDialogBody(
                    s.statusLabel(demande.statut),
                    s.statusLabel(suivant),
                  ),
                ),
          icon: const Icon(Icons.arrow_forward),
          label: Text(s.progressTo(s.statusLabel(suivant))),
        ),
      ),
    ];
  }

  Widget _barreAction(Widget bouton) {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: bouton,
      ),
    );
  }
}
