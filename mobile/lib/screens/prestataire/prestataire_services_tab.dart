import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/services_provider.dart';
import '../../widgets/refreshable_state.dart';
import 'create_service_screen.dart';

/// Onglet prestataire "Services" : catalogue des services, avec un bouton
/// pour en proposer un nouveau (seuls les prestataires peuvent en créer
/// côté API).
class PrestataireServicesTab extends StatefulWidget {
  const PrestataireServicesTab({super.key});

  @override
  State<PrestataireServicesTab> createState() => _PrestataireServicesTabState();
}

class _PrestataireServicesTabState extends State<PrestataireServicesTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ServicesProvider>().charger());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Services')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateServiceScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: RefreshableState(
        enChargement: provider.etat == ChargementEtat.initial || provider.etat == ChargementEtat.chargement,
        erreur: provider.etat == ChargementEtat.erreur ? provider.messageErreur : null,
        estVide: provider.etat == ChargementEtat.succes && provider.services.isEmpty,
        messageVide: "Aucun service pour le moment.\nAjoutez-en un avec le bouton ci-dessous.",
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
                trailing: Text('${service.prixIndicatif} €', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            );
          },
        ),
      ),
    );
  }
}
