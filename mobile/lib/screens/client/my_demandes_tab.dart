import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/demandes_provider.dart';
import '../../providers/locale_provider.dart';
import '../../routes.dart';
import '../../theme/format_utils.dart';
import '../../theme/service_icons.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/refreshable_state.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/status_filter_chips.dart';

/// Onglet client "Mes demandes" : historique des demandes du client
/// connecté, avec badge de statut coloré. Le détail (bouton Annuler /
/// Payer selon le statut) est géré par DemandeDetailScreen.
class MyDemandesTab extends StatefulWidget {
  const MyDemandesTab({super.key});

  @override
  State<MyDemandesTab> createState() => _MyDemandesTabState();
}

class _MyDemandesTabState extends State<MyDemandesTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<DemandesProvider>().charger(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DemandesProvider>();
    final s = context.watch<LocaleProvider>().s;
    final fr = context.watch<LocaleProvider>().locale.name == 'fr';
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.myRequests),
        actions: [
          IconButton(
            onPressed: provider.rafraichir,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchField(
              hintText: s.searchRequestHint,
              onChanged: (texte) => provider.rechercher(texte),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: StatusFilterChips(
              s: s,
              valeur: provider.filtreStatut,
              onChanged: (statut) => provider.filtrerParStatut(statut),
            ),
          ),
          if (provider.horsLigne)
            OfflineBanner(
              depuis: provider.dateCache,
              fr: fr,
              label: s.offlineCachedData,
            ),
          Expanded(
            child: RefreshableState(
              enChargement:
                  provider.etat == ChargementEtat.initial ||
                  provider.etat == ChargementEtat.chargement,
              erreur: provider.etat == ChargementEtat.erreur
                  ? provider.messageErreur
                  : null,
              estVide:
                  provider.etat == ChargementEtat.succes &&
                  provider.demandes.isEmpty,
              messageVide:
                  provider.recherche.isNotEmpty || provider.filtreStatut != null
                  ? s.noSearchResults
                  : s.noRequestClient,
              iconeVide: Icons.list_alt_outlined,
              onRefresh: provider.rafraichir,
              onRetry: provider.charger,
              constructeurListe: () => ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: provider.demandes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final demande = provider.demandes[i];
                  final nom =
                      demande.serviceNom ?? 'Service #${demande.serviceId}';
                  return Material(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.demandeDetail,
                        arguments: demande.id,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                iconForServiceName(nom),
                                color: scheme.onPrimaryContainer,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          nom,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(statut: demande.statut),
                                      if (demande.paye) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scheme.primaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.check_circle,
                                                size: 12,
                                                color:
                                                    scheme.onPrimaryContainer,
                                              ),
                                              const SizedBox(width: 3),
                                              Text(
                                                s.paidLabel,
                                                style: TextStyle(
                                                  color:
                                                      scheme.onPrimaryContainer,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.place,
                                        size: 15,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          demande.adresse,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (demande.dateCreation != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      relativeTime(
                                        demande.dateCreation!,
                                        fr: fr,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant
                                            .withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
