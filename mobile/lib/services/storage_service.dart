import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encapsule le stockage sécurisé des jetons JWT (access + refresh).
///
/// Utilise flutter_secure_storage, qui s'appuie sur l'Android Keystore
/// (EncryptedSharedPreferences) pour chiffrer les valeurs sur le disque :
/// contrairement à SharedPreferences classique, les jetons ne sont jamais
/// écrits en clair. C'est l'exigence du test ("jeton stocké de façon
/// sécurisée, pas en clair").
class StorageService {
  static const _cleAccess = 'access_token';
  static const _cleRefresh = 'refresh_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Enregistre les deux jetons obtenus après un login réussi.
  Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    await _storage.write(key: _cleAccess, value: access);
    await _storage.write(key: _cleRefresh, value: refresh);
  }

  /// Remplace uniquement l'access token, après un rafraîchissement réussi.
  Future<void> saveAccessToken(String access) async {
    await _storage.write(key: _cleAccess, value: access);
  }

  Future<String?> getAccessToken() => _storage.read(key: _cleAccess);

  Future<String?> getRefreshToken() => _storage.read(key: _cleRefresh);

  /// Supprime les jetons (déconnexion volontaire ou session expirée).
  Future<void> clearTokens() async {
    await _storage.delete(key: _cleAccess);
    await _storage.delete(key: _cleRefresh);
  }

  /// Indique si une session existait déjà (utilisé au démarrage de l'app).
  Future<bool> hasTokens() async {
    final refresh = await getRefreshToken();
    return refresh != null;
  }
}
