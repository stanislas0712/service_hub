import 'package:flutter/foundation.dart';

import '../models/service_model.dart';
import '../services/api_exception.dart';
import '../services/services_api.dart';

/// États possibles d'un chargement de liste (affiché via LoadingView /
/// ErrorView / EmptyView selon le cas).
enum ChargementEtat { initial, chargement, succes, erreur }

/// Gère la liste des services proposés (onglet Services du client).
class ServicesProvider extends ChangeNotifier {
  final ServicesApi servicesApi;
  ServicesProvider(this.servicesApi);

  ChargementEtat etat = ChargementEtat.initial;
  List<ServiceModel> services = [];
  String? messageErreur;
  String recherche = '';

  Future<void> charger() async {
    etat = ChargementEtat.chargement;
    notifyListeners();
    try {
      final reponse = await servicesApi.fetchServices(recherche: recherche);
      services = reponse.results;
      etat = ChargementEtat.succes;
    } on ApiException catch (e) {
      messageErreur = e.message;
      etat = ChargementEtat.erreur;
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
}
