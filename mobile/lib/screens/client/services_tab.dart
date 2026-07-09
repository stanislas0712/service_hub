import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/services_provider.dart';
import '../../routes.dart';
import '../../theme/service_icons.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/refreshable_state.dart';
import '../../widgets/search_field.dart';
import '../create_service_screen.dart';
import 'create_demande_screen.dart';

/// Onglet client "Accueil" : catalogue des services disponibles, avec
/// pull-to-refresh. Un tap sur un service ouvre l'écran de création de
/// demande avec ce service déjà pré-sélectionné.
class ServicesTab extends StatefulWidget {
  const ServicesTab({super.key});

  @override
  State<ServicesTab> createState() => _ServicesTabState();
}

class _ServicesTabState extends State<ServicesTab> {
  @override
  void initState() {
    super.initState();
    // Différé après le premier frame : context.read est utilisable en
    // toute sécurité une fois l'arbre de widgets construit.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ServicesProvider>().charger(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicesProvider>();
    final s = context.watch<LocaleProvider>().s;
    final scheme = Theme.of(context).colorScheme;
    final utilisateur = context.watch<AuthProvider>().utilisateur;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CreateServiceScreen(
              onCreated: (service) => Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => CreateDemandeScreen(service: service),
                ),
              ),
            ),
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(s.createServiceClient),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.hello},',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        utilisateur?.username ?? '',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: provider.rafraichir,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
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
                    : s.noServiceYet,
                iconeVide: Icons.design_services_outlined,
                onRefresh: provider.rafraichir,
                onRetry: provider.charger,
                constructeurListe: () => GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.createDemande,
                          arguments: service,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: scheme.outlineVariant),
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
                                '${s.from} ${service.prixIndicatif} FCFA',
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
      ),
    );
  }
}
