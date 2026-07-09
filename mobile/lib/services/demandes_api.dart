import 'package:dio/dio.dart';

import '../models/demande.dart';
import '../models/paginated_response.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Appels réseau liés aux demandes de service.
class DemandesApi {
  final ApiClient apiClient;
  DemandesApi(this.apiClient);

  /// Le backend filtre automatiquement selon le rôle porté par le token :
  /// un client ne voit que ses propres demandes, un prestataire ne voit
  /// que celles qui lui sont assignées. Un seul appel suffit donc pour
  /// les deux rôles.
  Future<PaginatedResponse<Demande>> fetchDemandes({
    int page = 1,
    String? recherche,
    DemandeStatut? statut,
  }) async {
    try {
      final reponse = await apiClient.dio.get(
        '/demandes/',
        queryParameters: {
          'page': page,
          if (recherche != null && recherche.isNotEmpty) 'q': recherche,
          if (statut != null) 'statut': statut.valeurApi,
        },
      );
      return PaginatedResponse.fromJson(reponse.data, Demande.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Demande> fetchDemande(int id) async {
    try {
      final reponse = await apiClient.dio.get('/demandes/$id/');
      return Demande.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Demande> creerDemande({
    required int serviceId,
    required String description,
    required String adresse,
  }) async {
    try {
      final reponse = await apiClient.dio.post(
        '/demandes/',
        data: {
          'service': serviceId,
          'description': description,
          'adresse': adresse,
        },
      );
      return Demande.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Demande> changerStatut(int id, DemandeStatut nouveauStatut) async {
    try {
      final reponse = await apiClient.dio.patch(
        '/demandes/$id/statut/',
        data: {'statut': nouveauStatut.valeurApi},
      );
      return Demande.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Simulation de paiement. L'API ne renvoie pas forcément la demande
  /// mise à jour : l'appelant recharge la demande après un succès.
  Future<void> payer(int id) async {
    try {
      await apiClient.dio.post('/demandes/$id/paiement/');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
