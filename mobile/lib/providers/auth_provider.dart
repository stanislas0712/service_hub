import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

/// État global de la session utilisateur (connecté ou non, profil, rôle).
enum AuthStatus { verificationEnCours, authentifie, nonAuthentifie }

class AuthProvider extends ChangeNotifier {
  final AuthService authService;
  final StorageService storage;

  AuthProvider({required this.authService, required this.storage});

  AuthStatus status = AuthStatus.verificationEnCours;
  AppUser? utilisateur;
  bool chargement = false;
  String? erreur;

  /// Appelé au démarrage de l'app (écran Splash) : si des jetons existent
  /// déjà en stockage sécurisé, on tente de récupérer le profil pour
  /// rester connecté sans redemander le login à chaque lancement.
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
