import 'package:flutter/material.dart';

import '../models/demande.dart';

/// Badge coloré représentant le statut d'une demande (nouvelle, en_cours,
/// terminee, annulee), utilisé dans les listes et l'écran de détail.
class StatusBadge extends StatelessWidget {
  final DemandeStatut statut;
  const StatusBadge({super.key, required this.statut});

  Color _couleur() {
    switch (statut) {
      case DemandeStatut.nouvelle:
        return Colors.blue;
      case DemandeStatut.enCours:
        return Colors.orange;
      case DemandeStatut.terminee:
        return Colors.green;
      case DemandeStatut.annulee:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final couleur = _couleur();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: couleur),
      ),
      child: Text(
        statut.libelle,
        style: TextStyle(color: couleur, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}
