import 'package:dio/dio.dart';

import '../models/paginated_response.dart';
import '../models/service_model.dart';
import 'api_client.dart';
import 'api_exception.dart';

/// Appels réseau liés au catalogue de services (GET /services/).
class ServicesApi {
  final ApiClient apiClient;
  ServicesApi(this.apiClient);

  Future<PaginatedResponse<ServiceModel>> fetchServices({
    int page = 1,
    String? recherche,
  }) async {
    try {
      final reponse = await apiClient.dio.get(
        '/services/',
        queryParameters: {
          'page': page,
          if (recherche != null && recherche.isNotEmpty) 'q': recherche,
        },
      );
      return PaginatedResponse.fromJson(reponse.data, ServiceModel.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Ouvert au client comme au prestataire (voir ServiceDetailView côté API).
  Future<ServiceModel> creerService({
    required String nom,
    required String description,
    required String prixIndicatif,
  }) async {
    try {
      final reponse = await apiClient.dio.post(
        '/services/',
        data: {
          'nom': nom,
          'description': description,
          'prix_indicatif': prixIndicatif,
        },
      );
      return ServiceModel.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Réservé aux prestataires côté API : le backend renvoie 403 sinon.
  Future<ServiceModel> modifierService({
    required int id,
    required String nom,
    required String description,
    required String prixIndicatif,
  }) async {
    try {
      final reponse = await apiClient.dio.patch(
        '/services/$id/',
        data: {
          'nom': nom,
          'description': description,
          'prix_indicatif': prixIndicatif,
        },
      );
      return ServiceModel.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
