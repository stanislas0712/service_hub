import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';

/// Gère la langue choisie par l'utilisateur (français ou anglais),
/// persistée sur l'appareil.
class LocaleProvider extends ChangeNotifier {
  static const _cleStockage = 'app_locale';

  AppLocale _locale = AppLocale.fr;
  AppLocale get locale => _locale;
  Strings get s => Strings(_locale);

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final valeur = prefs.getString(_cleStockage);
    _locale = valeur == 'en' ? AppLocale.en : AppLocale.fr;
    notifyListeners();
  }

  Future<void> changer(AppLocale nouvelleLocale) async {
    _locale = nouvelleLocale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleStockage, nouvelleLocale.name);
  }
}
