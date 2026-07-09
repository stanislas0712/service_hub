import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/demande.dart';
import '../providers/locale_provider.dart';
import '../theme/app_theme.dart';

/// Badge coloré représentant le statut d'une demande (nouvelle, en_cours,
/// terminee, annulee), avec une pastille — utilisé dans les listes et
/// l'écran de détail. Les couleurs suivent exactement celles de la
/// maquette de design, distinctes en clair et en sombre.
class StatusBadge extends StatelessWidget {
  final DemandeStatut statut;
  const StatusBadge({super.key, required this.statut});

  @override
  Widget build(BuildContext context) {
    final couleurs = StatusColors.of(statut, Theme.of(context).brightness);
    final libelle = context.watch<LocaleProvider>().s.statusLabel(statut);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleurs.fond,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: couleurs.pastille,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            libelle,
            style: TextStyle(
              color: couleurs.texte,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
