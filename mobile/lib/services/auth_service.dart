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

  /// Déconnexion : blackliste le refresh token côté serveur (pour qu'il
  /// ne puisse plus être rejoué s'il a fuité) avant de nettoyer le
  /// stockage local. L'échec de l'appel serveur (déjà hors ligne, jeton
  /// déjà expiré...) ne doit jamais empêcher la déconnexion locale.
  Future<void> logout() async {
    try {
      final refresh = await storage.getRefreshToken();
      if (refresh != null) {
        await apiClient.dio.post('/auth/logout/', data: {'refresh': refresh});
      }
    } on DioException catch (_) {
      // Volontairement silencieux : la déconnexion locale doit toujours
      // réussir, même sans réseau.
    } finally {
      await storage.clearTokens();
    }
  }

  /// Étape 1/2 de la réinitialisation de mot de passe : demande l'envoi
  /// d'un code par SMS (simulé côté backend) au numéro déclaré du compte.
  ///
  /// Renvoie le code en clair si le backend tourne en mode
  /// développement/démo (`code_demo`, absent en production) : il n'y a
  /// pas de vraie passerelle SMS dans ce périmètre, ce champ permet de
  /// tester le flux sans accès à la console du serveur.
  Future<String?> demanderCodeReinitialisation({
    required String username,
    required String telephone,
  }) async {
    try {
      final reponse = await apiClient.dio.post(
        '/auth/mot-de-passe-oublie/demander-code/',
        data: {'username': username, 'telephone': telephone},
      );
      return (reponse.data as Map<String, dynamic>)['code_demo'] as String?;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Étape 2/2 : confirme le code reçu et fixe le nouveau mot de passe.
  Future<void> confirmerReinitialisation({
    required String username,
    required String code,
    required String nouveauMotDePasse,
  }) async {
    try {
      await apiClient.dio.post(
        '/auth/mot-de-passe-oublie/confirmer/',
        data: {
          'username': username,
          'code': code,
          'nouveau_mot_de_passe': nouveauMotDePasse,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
