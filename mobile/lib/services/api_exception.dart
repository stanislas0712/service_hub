import 'package:dio/dio.dart';

/// Exception "métier" portant un message déjà lisible pour l'utilisateur.
///
/// Toute la logique de traduction des erreurs Dio (timeout, serveur
/// injoignable, erreurs 4xx/5xx avec corps JSON DRF) est centralisée ici
/// pour ne pas la dupliquer dans chaque écran.
class ApiException implements Exception {
  final String message;
  // true pour un vrai problème de connectivité (timeout, serveur injoignable,
  // pas de réseau) : c'est uniquement dans ce cas que les écrans à liste
  // retombent sur le cache local plutôt que d'afficher une simple erreur.
  final bool estErreurReseau;
  ApiException(this.message, {this.estErreurReseau = false});

  factory ApiException.fromDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          'Le serveur met trop de temps à répondre. Réessayez.',
          estErreurReseau: true,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          "Impossible de joindre le serveur. Vérifiez l'URL de l'API (Paramètres) et votre connexion.",
          estErreurReseau: true,
        );
      case DioExceptionType.badCertificate:
        return ApiException('Certificat de sécurité du serveur invalide.');
      case DioExceptionType.cancel:
        return ApiException('Requête annulée.');
      case DioExceptionType.badResponse:
        return ApiException(_messageDepuisReponse(error));
      default:
        return ApiException(
          "Erreur réseau inattendue. Vérifiez votre connexion et l'URL de l'API.",
          estErreurReseau: true,
        );
    }
  }

  /// Essaie d'extraire un message lisible du corps JSON renvoyé par Django
  /// REST Framework (ex : {"detail": "..."} ou {"champ": ["message"]}).
  static String _messageDepuisReponse(DioException error) {
    final statut = error.response?.statusCode;
    final donnees = error.response?.data;

    if (donnees is Map) {
      if (donnees['detail'] is String) return donnees['detail'] as String;
      // Erreurs de validation DRF, ex : {"username": ["Ce champ est requis."]}
      final premiereListe = donnees.values.firstWhere(
        (v) => v is List && v.isNotEmpty,
        orElse: () => null,
      );
      if (premiereListe != null) return premiereListe.first.toString();
      if (donnees.isNotEmpty) return donnees.values.first.toString();
    }

    if (statut == 401) return 'Identifiants invalides ou session expirée.';
    if (statut == 403) {
      return "Vous n'avez pas les droits pour effectuer cette action.";
    }
    if (statut == 404) return 'Ressource introuvable.';
    if (statut != null && statut >= 500) {
      return 'Erreur serveur, réessayez plus tard.';
    }
    return 'Une erreur est survenue (code $statut).';
  }
}
