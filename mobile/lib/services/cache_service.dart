import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Cache local très simple (lecture seule) pour permettre de consulter la
/// dernière liste chargée avec succès quand le réseau est indisponible.
///
/// Volontairement limité : pas de file d'actions à resynchroniser, pas de
/// création/modification hors-ligne — seulement afficher les dernières
/// données connues au lieu d'un écran d'erreur.
///
/// Passe par flutter_secure_storage (Keystore Android) plutôt que
/// SharedPreferences : ce cache contient des données personnelles
/// (profil, adresses des demandes, noms d'utilisateur) qui n'ont pas
/// plus vocation à traîner en clair sur le disque que les jetons JWT.
class CacheService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> sauvegarderListe(
    String cle,
    List<Map<String, dynamic>> donnees,
  ) async {
    await _storage.write(key: cle, value: jsonEncode(donnees));
    await _storage.write(
      key: '${cle}_date',
      value: DateTime.now().toIso8601String(),
    );
  }

  Future<List<Map<String, dynamic>>?> chargerListe(String cle) async {
    final brut = await _storage.read(key: cle);
    if (brut == null) return null;
    final liste = jsonDecode(brut) as List;
    return liste.cast<Map<String, dynamic>>();
  }

  Future<DateTime?> dateSauvegarde(String cle) async {
    final brut = await _storage.read(key: '${cle}_date');
    if (brut == null) return null;
    return DateTime.tryParse(brut);
  }

  /// Variante "objet unique" des méthodes ci-dessus, utilisée pour mettre
  /// en cache le profil de l'utilisateur connecté (voir AuthProvider).
  Future<void> sauvegarderObjet(
    String cle,
    Map<String, dynamic> donnees,
  ) async {
    await _storage.write(key: cle, value: jsonEncode(donnees));
  }

  Future<Map<String, dynamic>?> chargerObjet(String cle) async {
    final brut = await _storage.read(key: cle);
    if (brut == null) return null;
    return jsonDecode(brut) as Map<String, dynamic>;
  }
}
