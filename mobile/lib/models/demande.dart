/// Statuts possibles d'une demande, dans l'ordre du cycle de vie normal
/// (nouvelle -> en_cours -> terminee), avec "annulee" comme sortie possible
/// depuis "nouvelle".
enum DemandeStatut { nouvelle, enCours, terminee, annulee }

extension DemandeStatutX on DemandeStatut {
  /// Valeur telle qu'échangée avec l'API (snake_case côté Django).
  String get valeurApi {
    switch (this) {
      case DemandeStatut.nouvelle:
        return 'nouvelle';
      case DemandeStatut.enCours:
        return 'en_cours';
      case DemandeStatut.terminee:
        return 'terminee';
      case DemandeStatut.annulee:
        return 'annulee';
    }
  }

  static DemandeStatut fromApi(String? valeur) {
    switch (valeur) {
      case 'en_cours':
        return DemandeStatut.enCours;
      case 'terminee':
        return DemandeStatut.terminee;
      case 'annulee':
        return DemandeStatut.annulee;
      case 'nouvelle':
      default:
        return DemandeStatut.nouvelle;
    }
  }

  /// Statut suivant dans le cycle nouvelle -> en_cours -> terminee.
  /// Utilisé par l'écran prestataire pour proposer le bouton de
  /// progression. Retourne null s'il n'y a pas de statut suivant
  /// (demande déjà terminée ou annulée).
  DemandeStatut? get suivant {
    switch (this) {
      case DemandeStatut.nouvelle:
        return DemandeStatut.enCours;
      case DemandeStatut.enCours:
        return DemandeStatut.terminee;
      case DemandeStatut.terminee:
      case DemandeStatut.annulee:
        return null;
    }
  }
}

/// Modèle d'une demande de service.
///
/// Le champ `service` peut être renvoyé par l'API soit comme un simple id
/// (écriture), soit comme un objet imbriqué {id, nom, ...} (lecture) selon
/// le serializer DRF choisi côté backend : le parsing gère les deux cas.
class Demande {
  final int id;
  final int serviceId;
  final String? serviceNom;
  final String? servicePrix;
  final String description;
  final String adresse;
  final DemandeStatut statut;
  final String? clientUsername;
  final String? prestataireUsername;
  final DateTime? dateCreation;
  final bool paye;

  Demande({
    required this.id,
    required this.serviceId,
    this.serviceNom,
    this.servicePrix,
    required this.description,
    required this.adresse,
    required this.statut,
    this.clientUsername,
    this.prestataireUsername,
    this.dateCreation,
    this.paye = false,
  });

  factory Demande.fromJson(Map<String, dynamic> json) {
    final champService = json['service'];
    final int idService;
    String? nomService;
    if (champService is Map<String, dynamic>) {
      idService = champService['id'] as int;
      nomService = champService['nom'] as String?;
    } else {
      idService = champService as int;
      nomService = json['service_nom'] as String?;
    }

    final champClient = json['client'];
    final champPrestataire = json['prestataire'];

    return Demande(
      id: json['id'] as int,
      serviceId: idService,
      serviceNom: nomService,
      servicePrix: json['service_prix']?.toString(),
      description: json['description'] as String? ?? '',
      adresse: json['adresse'] as String? ?? '',
      statut: DemandeStatutX.fromApi(json['statut'] as String?),
      clientUsername:
          json['client_username'] as String? ??
          (champClient is Map ? champClient['username'] as String? : null),
      prestataireUsername:
          json['prestataire_username'] as String? ??
          (champPrestataire is Map
              ? champPrestataire['username'] as String?
              : null),
      dateCreation: _parserDate(json['date_creation'] ?? json['created_at']),
      paye: json['paye'] as bool? ?? false,
    );
  }

  static DateTime? _parserDate(dynamic valeur) {
    if (valeur == null) return null;
    return DateTime.tryParse(valeur.toString());
  }

  /// Utilisé uniquement pour la mise en cache locale (voir CacheService) :
  /// mêmes clés que fromJson pour un aller-retour fidèle.
  Map<String, dynamic> toJson() => {
    'id': id,
    'service': serviceId,
    'service_nom': serviceNom,
    'service_prix': servicePrix,
    'description': description,
    'adresse': adresse,
    'statut': statut.valeurApi,
    'client_username': clientUsername,
    'prestataire_username': prestataireUsername,
    'date_creation': dateCreation?.toIso8601String(),
    'paye': paye,
  };
}
