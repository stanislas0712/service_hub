import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Cache local très simple (lecture seule) pour permettre de consulter la
/// dernière liste chargée avec succès quand le réseau est indisponible.
///
/// Volontairement limité : pas de file d'actions à resynchroniser, pas de
/// création/modification hors-ligne — seulement afficher les dernières
/// données connues au lieu d'un écran d'erreur.
class CacheService {
  Future<void> sauvegarderListe(
    String cle,
    List<Map<String, dynamic>> donnees,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cle, jsonEncode(donnees));
    await prefs.setString('${cle}_date', DateTime.now().toIso8601String());
  }

  Future<List<Map<String, dynamic>>?> chargerListe(String cle) async {
    final prefs = await SharedPreferences.getInstance();
    final brut = prefs.getString(cle);
    if (brut == null) return null;
    final liste = jsonDecode(brut) as List;
    return liste.cast<Map<String, dynamic>>();
  }

  Future<DateTime?> dateSauvegarde(String cle) async {
    final prefs = await SharedPreferences.getInstance();
    final brut = prefs.getString('${cle}_date');
    if (brut == null) return null;
    return DateTime.tryParse(brut);
  }

  /// Variante "objet unique" des méthodes ci-dessus, utilisée pour mettre
  /// en cache le profil de l'utilisateur connecté (voir AuthProvider).
  Future<void> sauvegarderObjet(
    String cle,
    Map<String, dynamic> donnees,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cle, jsonEncode(donnees));
  }

  Future<Map<String, dynamic>?> chargerObjet(String cle) async {
    final prefs = await SharedPreferences.getInstance();
    final brut = prefs.getString(cle);
    if (brut == null) return null;
    return jsonDecode(brut) as Map<String, dynamic>;
  }
}
