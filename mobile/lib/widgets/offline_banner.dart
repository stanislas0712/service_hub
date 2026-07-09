import 'package:flutter/material.dart';

import '../theme/format_utils.dart';

/// Bandeau affiché au-dessus d'une liste quand les données proviennent du
/// cache local (réseau indisponible au dernier chargement), plutôt qu'un
/// simple écran d'erreur qui empêcherait de consulter les données déjà
/// connues.
class OfflineBanner extends StatelessWidget {
  final DateTime? depuis;
  final bool fr;
  final String label;

  const OfflineBanner({
    super.key,
    required this.depuis,
    required this.fr,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final horaire = depuis != null ? formatDate(depuis!, fr: fr) : '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: scheme.errorContainer,
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 16, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              horaire.isEmpty ? label : '$label ($horaire)',
              style: TextStyle(fontSize: 12, color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
