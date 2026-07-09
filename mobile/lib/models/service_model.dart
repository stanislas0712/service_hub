/// Modèle d'un service proposé, renvoyé par GET /services/.
class ServiceModel {
  final int id;
  final String nom;
  final String description;
  final String prixIndicatif;

  ServiceModel({
    required this.id,
    required this.nom,
    required this.description,
    required this.prixIndicatif,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] as int,
      nom: json['nom'] as String? ?? '',
      description: json['description'] as String? ?? '',
      // Le prix peut arriver en nombre (12.5) ou en chaîne ("12.50")
      // selon la sérialisation choisie côté Django (DecimalField).
      prixIndicatif: json['prix_indicatif']?.toString() ?? '',
    );
  }

  /// Utilisé uniquement pour la mise en cache locale (voir CacheService) :
  /// mêmes clés que fromJson pour un aller-retour fidèle.
  Map<String, dynamic> toJson() => {
    'id': id,
    'nom': nom,
    'description': description,
    'prix_indicatif': prixIndicatif,
  };
}
