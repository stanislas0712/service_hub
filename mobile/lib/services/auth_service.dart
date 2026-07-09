import 'package:dio/dio.dart';

import '../models/app_user.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'storage_service.dart';

/// Regroupe tous les appels réseau liés à l'authentification.
class AuthService {
  final ApiClient apiClient;
  final StorageService storage;

  AuthService({required this.apiClient, required this.storage});

  Future<void> register({
    required String username,
    required String telephone,
    required String password,
    required String role,
  }) async {
    try {
      await apiClient.dio.post(
        '/auth/register/',
        data: {
          'username': username,
          'telephone': telephone,
          'password': password,
          'role': role,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Se connecte et stocke immédiatement les jetons dans le stockage
  /// sécurisé, avant même que l'appelant n'en fasse quoi que ce soit.
  Future<void> login({
    required String username,
    required String password,
  }) async {
    try {
      final reponse = await apiClient.dio.post(
        '/auth/login/',
        data: {'username': username, 'password': password},
      );
      final access = reponse.data['access'] as String;
      final refresh = reponse.data['refresh'] as String;
      await storage.saveTokens(access: access, refresh: refresh);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AppUser> me() async {
    try {
      final reponse = await apiClient.dio.get('/auth/me/');
      return AppUser.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AppUser> updateProfile({
    required String username,
    required String telephone,
  }) async {
    try {
      final reponse = await apiClient.dio.patch(
        '/auth/me/',
        data: {'username': username, 'telephone': telephone},
      );
      return AppUser.fromJson(reponse.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> changePassword({
    required String ancienMotDePasse,
    required String nouveauMotDePasse,
  }) async {
    try {
      await apiClient.dio.post(
        '/auth/change-password/',
        data: {
          'ancien_mot_de_passe': ancienMotDePasse,
          'nouveau_mot_de_passe': nouveauMotDePasse,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> deleteAccount() async {
    try {
      await apiClient.dio.delete('/auth/me/');
      await storage.clearTokens();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> logout() async {
    await storage.clearTokens();
  }

  /// Réinitialise le mot de passe via username + téléphone (voir
  /// ForgotPasswordSerializer côté backend), sans authentification.
  Future<void> motDePasseOublie({
    required String username,
    required String telephone,
    required String nouveauMotDePasse,
  }) async {
    try {
      await apiClient.dio.post(
        '/auth/mot-de-passe-oublie/',
        data: {
          'username': username,
          'telephone': telephone,
          'nouveau_mot_de_passe': nouveauMotDePasse,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
