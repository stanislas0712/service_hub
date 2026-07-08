import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/services_provider.dart';
import '../../routes.dart';
import '../../widgets/refreshable_state.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ServicesProvider>().charger());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Services disponibles')),
      body: RefreshableState(
        enChargement: provider.etat == ChargementEtat.initial || provider.etat == ChargementEtat.chargement,
        erreur: provider.etat == ChargementEtat.erreur ? provider.messageErreur : null,
        estVide: provider.etat == ChargementEtat.succes && provider.services.isEmpty,
        messageVide: 'Aucun service disponible pour le moment.',
        iconeVide: Icons.design_services_outlined,
        onRefresh: provider.rafraichir,
        onRetry: provider.charger,
        constructeurListe: () => ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: provider.services.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final service = provider.services[i];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(service.nom, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(service.description),
                ),
                trailing: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${service.prixIndicatif} €', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.createDemande, arguments: service),
              ),
            );
          },
        ),
      ),
    );
  }
}
