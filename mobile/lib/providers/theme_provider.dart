import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gère le thème choisi par l'utilisateur (clair, sombre ou système),
/// persisté sur l'appareil.
class ThemeProvider extends ChangeNotifier {
  static const _cleStockage = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    _mode = _depuisTexte(prefs.getString(_cleStockage));
    notifyListeners();
  }

  Future<void> changer(ThemeMode nouveauMode) async {
    _mode = nouveauMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleStockage, nouveauMode.name);
  }

  ThemeMode _depuisTexte(String? valeur) {
    switch (valeur) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
