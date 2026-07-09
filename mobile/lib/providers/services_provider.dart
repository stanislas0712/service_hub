import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/service_model.dart';
import '../services/api_exception.dart';
import '../services/cache_service.dart';
import '../services/services_api.dart';

/// États possibles d'un chargement de liste (affiché via LoadingView /
/// ErrorView / EmptyView selon le cas).
enum ChargementEtat { initial, chargement, succes, erreur }

const _cleCache = 'cache_services';

/// Gère la liste des services proposés (onglet Services du client).
class ServicesProvider extends ChangeNotifier {
  final ServicesApi servicesApi;
  final CacheService cache;
  ServicesProvider(this.servicesApi, this.cache);

  ChargementEtat etat = ChargementEtat.initial;
  List<ServiceModel> services = [];
  String? messageErreur;
  String recherche = '';
  bool horsLigne = false;
  DateTime? dateCache;

  Future<void> charger() async {
    etat = ChargementEtat.chargement;
    notifyListeners();
    try {
      final reponse = await servicesApi.fetchServices(recherche: recherche);
      services = reponse.results;
      etat = ChargementEtat.succes;
      horsLigne = false;
      // On ne met en cache que la liste "de base" (sans recherche active),
      // pour garder ce cache simple et prévisible.
      if (recherche.isEmpty) {
        unawaited(
          cache.sauvegarderListe(
            _cleCache,
            services.map((s) => s.toJson()).toList(),
          ),
        );
      }
    } on ApiException catch (e) {
      final donneesCache = (e.estErreurReseau && recherche.isEmpty)
          ? await cache.chargerListe(_cleCache)
          : null;
      if (donneesCache != null) {
        services = donneesCache.map(ServiceModel.fromJson).toList();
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

  /// Utilisé par le pull-to-refresh.
  Future<void> rafraichir() => charger();

  /// Met à jour le texte de recherche et relance le chargement filtré.
  Future<void> rechercher(String texte) {
    recherche = texte;
    return charger();
  }

  /// Ajoute un service (prestataire) et l'insère dans la liste locale sans
  /// recharger toute la liste depuis le serveur.
  Future<ServiceModel> creerService({
    required String nom,
    required String description,
    required String prixIndicatif,
  }) async {
    final service = await servicesApi.creerService(
      nom: nom,
      description: description,
      prixIndicatif: prixIndicatif,
    );
    services = [...services, service];
    notifyListeners();
    return service;
  }

  /// Modifie un service existant (prestataire) et remplace l'entrée locale
  /// correspondante sans recharger toute la liste depuis le serveur.
  Future<ServiceModel> modifierService({
    required int id,
    required String nom,
    required String description,
    required String prixIndicatif,
  }) async {
    final service = await servicesApi.modifierService(
      id: id,
      nom: nom,
      description: description,
      prixIndicatif: prixIndicatif,
    );
    services = [
      for (final s in services)
        if (s.id == id) service else s,
    ];
    notifyListeners();
    return service;
  }
}
