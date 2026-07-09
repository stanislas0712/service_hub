import 'package:flutter/material.dart';

/// Associe une icône à un service à partir de mots-clés dans son nom,
/// pour un rendu visuel proche de la maquette sans dépendre d'un
/// identifiant fixe côté API (les services sont créés librement par les
/// prestataires).
IconData iconForServiceName(String nom) {
  final n = nom.toLowerCase();
  if (n.contains('plomb')) {
    return Icons.plumbing;
  }
  if (n.contains('nettoy') || n.contains('ménage') || n.contains('menage')) {
    return Icons.cleaning_services;
  }
  if (n.contains('livr')) {
    return Icons.local_shipping;
  }
  if (n.contains('électric') || n.contains('electric')) {
    return Icons.electrical_services;
  }
  if (n.contains('jardin')) {
    return Icons.yard;
  }
  if (n.contains('peintur')) {
    return Icons.format_paint;
  }
  if (n.contains('déménag') || n.contains('demenag')) {
    return Icons.local_shipping_outlined;
  }
  return Icons.design_services;
}
