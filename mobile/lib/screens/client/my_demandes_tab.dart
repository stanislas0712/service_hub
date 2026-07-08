import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/demandes_provider.dart';
import '../../routes.dart';
import '../../widgets/refreshable_state.dart';
import '../../widgets/status_badge.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<DemandesProvider>().charger());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DemandesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Mes demandes')),
      body: RefreshableState(
        enChargement: provider.etat == ChargementEtat.initial || provider.etat == ChargementEtat.chargement,
        erreur: provider.etat == ChargementEtat.erreur ? provider.messageErreur : null,
        estVide: provider.etat == ChargementEtat.succes && provider.demandes.isEmpty,
        messageVide: "Vous n'avez pas encore de demande.\nRendez-vous dans Services pour en créer une.",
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
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(
                  demande.serviceNom ?? 'Service #${demande.serviceId}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(demande.adresse),
                ),
                trailing: StatusBadge(statut: demande.statut),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.demandeDetail, arguments: demande.id),
              ),
            );
          },
        ),
      ),
    );
  }
}
