import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/demande.dart';
import '../services/api_exception.dart';
import '../services/cache_service.dart';
import '../services/demandes_api.dart';

enum ChargementEtat { initial, chargement, succes, erreur }

const _cleCache = 'cache_demandes';

/// Gère la liste des demandes.
///
/// Réutilisé à la fois par l'écran client "Mes demandes" et l'écran
/// prestataire "Demandes assignées" : l'API renvoie déjà des résultats
/// filtrés selon le rôle du token, donc un seul provider suffit pour les
/// deux cas d'usage (pas besoin de dupliquer la logique de chargement).
class DemandesProvider extends ChangeNotifier {
  final DemandesApi demandesApi;
  final CacheService cache;
  DemandesProvider(this.demandesApi, this.cache);

  ChargementEtat etat = ChargementEtat.initial;
  List<Demande> demandes = [];
  String? messageErreur;
  String recherche = '';
  DemandeStatut? filtreStatut;
  bool horsLigne = false;
  DateTime? dateCache;

  bool get _sansFiltre => recherche.isEmpty && filtreStatut == null;

  Future<void> charger() async {
    etat = ChargementEtat.chargement;
    notifyListeners();
    try {
      final reponse = await demandesApi.fetchDemandes(
        recherche: recherche,
        statut: filtreStatut,
      );
      demandes = reponse.results;
      etat = ChargementEtat.succes;
      horsLigne = false;
      // On ne met en cache que la liste "de base" (sans recherche/filtre
      // actif), pour garder ce cache simple et prévisible.
      if (_sansFiltre) {
        unawaited(
          cache.sauvegarderListe(
            _cleCache,
            demandes.map((d) => d.toJson()).toList(),
          ),
        );
      }
    } on ApiException catch (e) {
      final donneesCache = (e.estErreurReseau && _sansFiltre)
          ? await cache.chargerListe(_cleCache)
          : null;
      if (donneesCache != null) {
        demandes = donneesCache.map(Demande.fromJson).toList();
        dateCache = await cache.dateSauvegarde(_cleCache);
        horsLigne = true;
        etat = ChargementEtat.succes;
      } else {
        messageErreur = e.message;
        etat = ChargementEtat.erreur;
      }
    }
    notifyListeners();
  }

  Future<void> rafraichir() => charger();

  /// Met à jour le texte de recherche et relance le chargement filtré.
  Future<void> rechercher(String texte) {
    recherche = texte;
    return charger();
  }

  /// Change le filtre de statut (null = tous) et relance le chargement.
  Future<void> filtrerParStatut(DemandeStatut? statut) {
    filtreStatut = statut;
    return charger();
  }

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
