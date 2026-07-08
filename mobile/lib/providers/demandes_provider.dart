import 'package:flutter/foundation.dart';

import '../models/demande.dart';
import '../services/api_exception.dart';
import '../services/demandes_api.dart';

enum ChargementEtat { initial, chargement, succes, erreur }

/// Gère la liste des demandes.
///
/// Réutilisé à la fois par l'écran client "Mes demandes" et l'écran
/// prestataire "Demandes assignées" : l'API renvoie déjà des résultats
/// filtrés selon le rôle du token, donc un seul provider suffit pour les
/// deux cas d'usage (pas besoin de dupliquer la logique de chargement).
class DemandesProvider extends ChangeNotifier {
  final DemandesApi demandesApi;
  DemandesProvider(this.demandesApi);

  ChargementEtat etat = ChargementEtat.initial;
  List<Demande> demandes = [];
  String? messageErreur;

  Future<void> charger() async {
    etat = ChargementEtat.chargement;
    notifyListeners();
    try {
      final reponse = await demandesApi.fetchDemandes();
      demandes = reponse.results;
      etat = ChargementEtat.succes;
    } on ApiException catch (e) {
      messageErreur = e.message;
      etat = ChargementEtat.erreur;
    }
    notifyListeners();
  }

  Future<void> rafraichir() => charger();

  /// Met à jour une demande dans la liste locale après une action
  /// (changement de statut, paiement), sans recharger toute la liste
  /// depuis le serveur.
  void remplacer(Demande demandeMaj) {
    final index = demandes.indexWhere((d) => d.id == demandeMaj.id);
    if (index != -1) {
      demandes[index] = demandeMaj;
      notifyListeners();
    }
  }
}
