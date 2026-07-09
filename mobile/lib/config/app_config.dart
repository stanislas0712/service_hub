import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Configuration de l'application : gère l'URL de l'API.
///
/// L'URL par défaut vient de --dart-define=API_URL=... (utile pour le build
/// et pour les tests). Elle peut ensuite être surchargée par l'utilisateur
/// depuis l'écran Paramètres ; dans ce cas la valeur choisie est persistée
/// sur l'appareil via SharedPreferences (ce n'est pas une donnée sensible,
/// contrairement aux jetons JWT qui eux passent par le stockage sécurisé).
class AppConfig extends ChangeNotifier {
  // Valeur injectée à la compilation, avec une valeur de secours.
  // Adresse Wi-Fi de la machine qui héberge l'API (voir README) : le
  // téléphone et le PC doivent être sur le même réseau. C'est le mode
  // attendu pour un APK autonome (pas d'USB/ADB requis, contrairement à
  // 127.0.0.1 qui dépend d'un tunnel `adb reverse`). Sur un émulateur
  // Android, utiliser plutôt 10.0.2.2 (adresse spéciale qui pointe vers
  // le "localhost" de la machine hôte).
  static const String _defaultApiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://172.16.172.33:8000/api',
  );

  static const String _cleStockage = 'api_url';

  String _apiUrl = _defaultApiUrl;

  /// URL actuellement utilisée par le client HTTP.
  String get apiUrl => _apiUrl;

  /// URL de secours, affichée sur l'écran Paramètres pour permettre une
  /// réinitialisation rapide.
  String get defaultApiUrl => _defaultApiUrl;

  /// Recharge, au démarrage, l'URL éventuellement enregistrée par
  /// l'utilisateur lors d'une session précédente.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final sauvegardee = prefs.getString(_cleStockage);
    if (sauvegardee != null && sauvegardee.isNotEmpty) {
      _apiUrl = sauvegardee;
      notifyListeners();
    }
  }

  /// Change et persiste l'URL de l'API (utilisé par l'écran Paramètres).
  Future<void> setApiUrl(String url) async {
    final nettoyee = url.trim();
    if (nettoyee.isEmpty) return;
    _apiUrl = nettoyee;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleStockage, nettoyee);
    notifyListeners();
  }

  /// Revient à l'URL par défaut fournie via --dart-define.
  Future<void> resetToDefault() async {
    await setApiUrl(_defaultApiUrl);
  }
}
