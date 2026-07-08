import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/demandes_provider.dart';
import '../../routes.dart';
import '../../widgets/refreshable_state.dart';
import '../../widgets/status_badge.dart';

/// Onglet prestataire : demandes qui lui sont assignées. L'API filtre
/// déjà selon le rôle porté par le token, donc l'appel réseau est le
/// même que côté client (voir DemandesProvider).
class PrestataireDemandesTab extends StatefulWidget {
  const PrestataireDemandesTab({super.key});

  @override
  State<PrestataireDemandesTab> createState() => _PrestataireDemandesTabState();
}

class _PrestataireDemandesTabState extends State<PrestataireDemandesTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<DemandesProvider>().charger());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DemandesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Demandes assignées')),
      body: RefreshableState(
        enChargement: provider.etat == ChargementEtat.initial || provider.etat == ChargementEtat.chargement,
        erreur: provider.etat == ChargementEtat.erreur ? provider.messageErreur : null,
        estVide: provider.etat == ChargementEtat.succes && provider.demandes.isEmpty,
        messageVide: 'Aucune demande ne vous est assignée pour le moment.',
        iconeVide: Icons.assignment_outlined,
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
