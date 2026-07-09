import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../services/cache_service.dart';
import '../services/storage_service.dart';

/// État global de la session utilisateur (connecté ou non, profil, rôle).
enum AuthStatus { verificationEnCours, authentifie, nonAuthentifie }

const _cleCacheProfil = 'cache_profil';

class AuthProvider extends ChangeNotifier {
  final AuthService authService;
  final StorageService storage;
  final CacheService cache;

  AuthProvider({
    required this.authService,
    required this.storage,
    required this.cache,
  });

  AuthStatus status = AuthStatus.verificationEnCours;
  AppUser? utilisateur;
  bool chargement = false;
  String? erreur;
  // true si la session au démarrage n'a pas pu être vérifiée auprès du
  // serveur (pas de réseau) et repose uniquement sur le profil mis en
  // cache : les écrans de liste retomberont eux aussi sur leur cache.
  bool horsLigne = false;

  /// Appelé au démarrage de l'app (écran Splash) : si des jetons existent
  /// déjà en stockage sécurisé, on tente de récupérer le profil pour
  /// rester connecté sans redemander le login à chaque lancement. Si le
  /// réseau est indisponible, on utilise le dernier profil mis en cache
  /// plutôt que de déconnecter l'utilisateur (les jetons restent valides
  /// côté serveur, seule la vérification a échoué).
  Future<void> verifierSessionExistante() async {
    final possedeJetons = await storage.hasTokens();
    if (!possedeJetons) {
      status = AuthStatus.nonAuthentifie;
      notifyListeners();
      return;
    }
    try {
      utilisateur = await authService.me();
      status = AuthStatus.authentifie;
      horsLigne = false;
      unawaited(cache.sauvegarderObjet(_cleCacheProfil, utilisateur!.toJson()));
    } on ApiException catch (e) {
      final profilCache = e.estErreurReseau
          ? await cache.chargerObjet(_cleCacheProfil)
          : null;
      if (profilCache != null) {
        utilisateur = AppUser.fromJson(profilCache);
        status = AuthStatus.authentifie;
        horsLigne = true;
      } else {
        await storage.clearTokens();
        status = AuthStatus.nonAuthentifie;
      }
    } catch (_) {
      await storage.clearTokens();
      status = AuthStatus.nonAuthentifie;
    }
    notifyListeners();
  }

  Future<bool> connecter({
    required String username,
    required String password,
  }) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await authService.login(username: username, password: password);
      utilisateur = await authService.me();
      status = AuthStatus.authentifie;
      horsLigne = false;
      unawaited(cache.sauvegarderObjet(_cleCacheProfil, utilisateur!.toJson()));
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<bool> inscrire({
    required String username,
    required String telephone,
    required String password,
    required String role,
  }) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await authService.register(
        username: username,
        telephone: telephone,
        password: password,
        role: role,
      );
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<bool> modifierProfil({
    required String username,
    required String telephone,
  }) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      utilisateur = await authService.updateProfile(
        username: username,
        telephone: telephone,
      );
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<bool> changerMotDePasse({
    required String ancien,
    required String nouveau,
  }) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await authService.changePassword(
        ancienMotDePasse: ancien,
        nouveauMotDePasse: nouveau,
      );
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<bool> supprimerCompte() async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await authService.deleteAccount();
      utilisateur = null;
      status = AuthStatus.nonAuthentifie;
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  // Code renvoyé par le backend en mode développement/démo uniquement
  // (pas de vraie passerelle SMS dans ce périmètre) : permet à l'écran
  // "Mot de passe oublié" de l'afficher pour tester le flux sans accès
  // à la console du serveur. Toujours null en production.
  String? codeDemo;

  /// Étape 1/2 de la réinitialisation de mot de passe, depuis l'écran de
  /// connexion, sans session existante : demande l'envoi d'un code par SMS.
  Future<bool> demanderCodeReinitialisation({
    required String username,
    required String telephone,
  }) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      codeDemo = await authService.demanderCodeReinitialisation(
        username: username,
        telephone: telephone,
      );
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  /// Étape 2/2 : confirme le code reçu et fixe le nouveau mot de passe.
  Future<bool> confirmerReinitialisation({
    required String username,
    required String code,
    required String nouveauMotDePasse,
  }) async {
    chargement = true;
    erreur = null;
    notifyListeners();
    try {
      await authService.confirmerReinitialisation(
        username: username,
        code: code,
        nouveauMotDePasse: nouveauMotDePasse,
      );
      return true;
    } on ApiException catch (e) {
      erreur = e.message;
      return false;
    } finally {
      chargement = false;
      notifyListeners();
    }
  }

  Future<void> deconnecter() async {
    await authService.logout();
    utilisateur = null;
    status = AuthStatus.nonAuthentifie;
    notifyListeners();
  }

  /// Appelé par l'ApiClient quand le refresh token est invalide : on
  /// referme la session sans appel réseau supplémentaire, l'UI renvoie
  /// alors l'utilisateur vers l'écran de connexion.
  void sessionExpiree() {
    utilisateur = null;
    status = AuthStatus.nonAuthentifie;
    notifyListeners();
  }
}
