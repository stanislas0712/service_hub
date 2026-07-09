import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import '../config/app_config.dart';
import 'storage_service.dart';

/// Client HTTP central de l'application, construit autour d'une seule
/// instance de Dio partagée par tous les services d'API.
///
/// Un intercepteur unique gère :
/// - l'ajout automatique du header `Authorization: Bearer <access>` sur
///   toutes les routes protégées ;
/// - le rafraîchissement automatique du token en cas de 401, puis le
///   rejeu de la requête d'origine avec le nouveau token ;
/// - la notification (via [onSessionExpired]) quand le refresh échoue,
///   pour que l'application renvoie l'utilisateur vers l'écran de
///   connexion.
class ApiClient {
  final AppConfig config;
  final StorageService storage;

  /// Appelé quand le refresh token est lui-même invalide/expiré : la
  /// session doit être fermée côté application (retour au login).
  void Function()? onSessionExpired;

  late final Dio dio;

  ApiClient({required this.config, required this.storage}) {
    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // L'URL de base peut changer à tout moment depuis l'écran
          // Paramètres : on la relit à chaque requête plutôt que de la
          // figer une seule fois à la création du client.
          options.baseUrl = config.apiUrl;

          if (!_estRoutePubliqueAuth(options.path)) {
            final token = await storage.getAccessToken();
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final estNonAutorise = error.response?.statusCode == 401;
          final dejaRejouee = error.requestOptions.extra['dejaRejouee'] == true;
          final routePublique = _estRoutePubliqueAuth(
            error.requestOptions.path,
          );

          if (estNonAutorise && !routePublique && !dejaRejouee) {
            final rafraichi = await _tenterRafraichissement();
            if (rafraichi) {
              try {
                final reponse = await _rejouerRequete(error.requestOptions);
                return handler.resolve(reponse);
              } catch (_) {
                // Le rejeu échoue malgré le rafraîchissement : l'erreur
                // d'origine remonte normalement à l'appelant.
              }
            } else {
              // Le refresh token est invalide/expiré : on ferme la session.
              await storage.clearTokens();
              onSessionExpired?.call();
            }
          }
          handler.next(error);
        },
      ),
    );

    // En debug uniquement : affiche chaque requête/réponse/erreur dans la
    // console (utile via `flutter run` pour diagnostiquer un problème
    // réseau — ex. "impossible de joindre le serveur" — quand l'erreur
    // affichée à l'écran ne suffit pas à comprendre la cause exacte).
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true, error: true),
      );
    }
  }

  /// Routes qui ne doivent jamais recevoir de header Authorization ni
  /// déclencher de tentative de rafraîchissement en cas d'échec.
  bool _estRoutePubliqueAuth(String path) {
    return path.contains('/auth/login') ||
        path.contains('/auth/register') ||
        path.contains('/auth/refresh') ||
        path.contains('/auth/mot-de-passe-oublie');
  }

  Future<Response<dynamic>> _rejouerRequete(
    RequestOptions requeteOriginale,
  ) async {
    final token = await storage.getAccessToken();
    requeteOriginale.headers['Authorization'] = 'Bearer $token';
    requeteOriginale.extra['dejaRejouee'] = true;
    return dio.fetch(requeteOriginale);
  }

  /// Tente d'obtenir un nouvel access token grâce au refresh token stocké.
  /// Utilise un Dio "nu", sans intercepteur, pour éviter toute récursion
  /// infinie si l'appel de rafraîchissement échouait lui aussi en 401.
  Future<bool> _tenterRafraichissement() async {
    final refreshToken = await storage.getRefreshToken();
    if (refreshToken == null) return false;

    try {
      final dioNu = Dio(
        BaseOptions(
          baseUrl: config.apiUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      final reponse = await dioNu.post(
        '/auth/refresh/',
        data: {'refresh': refreshToken},
      );
      final nouvelAccess = reponse.data['access'] as String;
      await storage.saveAccessToken(nouvelAccess);
      return true;
    } catch (_) {
      return false;
    }
  }
}
