import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/demande.dart';

/// Rangée de filtres par statut (Toutes / Nouvelle / En cours / Terminée /
/// Annulée), utilisée au-dessus des listes de demandes.
class StatusFilterChips extends StatelessWidget {
  final Strings s;
  final DemandeStatut? valeur;
  final ValueChanged<DemandeStatut?> onChanged;

  const StatusFilterChips({
    super.key,
    required this.s,
    required this.valeur,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final options = <MapEntry<String, DemandeStatut?>>[
      MapEntry(s.filterAll, null),
      MapEntry(s.statusNouvelle, DemandeStatut.nouvelle),
      MapEntry(s.statusEnCours, DemandeStatut.enCours),
      MapEntry(s.statusTerminee, DemandeStatut.terminee),
      MapEntry(s.statusAnnulee, DemandeStatut.annulee),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(option.key),
                selected: valeur == option.value,
                onSelected: (_) => onChanged(option.value),
              ),
            ),
        ],
      ),
    );
  }
}
