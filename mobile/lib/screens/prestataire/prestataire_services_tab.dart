import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../providers/services_provider.dart';
import '../../theme/service_icons.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/refreshable_state.dart';
import '../../widgets/search_field.dart';
import '../create_service_screen.dart';

/// Onglet prestataire "Services" : catalogue des services, avec un bouton
/// pour en proposer un nouveau et un tap sur une carte existante pour la
/// modifier (seuls les prestataires peuvent créer/modifier côté API).
class PrestataireServicesTab extends StatefulWidget {
  const PrestataireServicesTab({super.key});

  @override
  State<PrestataireServicesTab> createState() => _PrestataireServicesTabState();
}

class _PrestataireServicesTabState extends State<PrestataireServicesTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ServicesProvider>().charger(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicesProvider>();
    final s = context.watch<LocaleProvider>().s;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.services),
        actions: [
          IconButton(
            onPressed: provider.rafraichir,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CreateServiceScreen())),
        icon: const Icon(Icons.add),
        label: Text(s.addService),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchField(
              hintText: s.searchServiceHint,
              onChanged: (texte) => provider.rechercher(texte),
            ),
          ),
          if (provider.horsLigne)
            OfflineBanner(
              depuis: provider.dateCache,
              fr: s.locale.name == 'fr',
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
                  provider.services.isEmpty,
              messageVide: provider.recherche.isNotEmpty
                  ? s.noSearchResults
                  : s.noServiceYetProvider,
              iconeVide: Icons.design_services_outlined,
              onRefresh: provider.rafraichir,
              onRetry: provider.charger,
              constructeurListe: () => GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
                itemCount: provider.services.length,
                itemBuilder: (context, i) {
                  final service = provider.services[i];
                  return Material(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CreateServiceScreen(service: service),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: scheme.outlineVariant),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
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
                                iconForServiceName(service.nom),
                                color: scheme.onPrimaryContainer,
                                size: 24,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              service.nom,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${service.prixIndicatif} FCFA',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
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
