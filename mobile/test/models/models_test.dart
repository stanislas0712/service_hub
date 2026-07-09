// Tests unitaires du parsing JSON des modèles, sans dépendance réseau.
import 'package:flutter_test/flutter_test.dart';
import 'package:servicehub_mobile/models/demande.dart';
import 'package:servicehub_mobile/models/service_model.dart';

void main() {
  test(
    'Demande.fromJson gère un service en id simple ou en objet imbriqué',
    () {
      final avecIdSimple = Demande.fromJson({
        'id': 1,
        'service': 3,
        'service_nom': 'Nettoyage',
        'description': 'Nettoyage complet',
        'adresse': '12 rue des Lilas',
        'statut': 'en_cours',
        'client_username': 'alice',
      });

      expect(avecIdSimple.id, 1);
      expect(avecIdSimple.serviceId, 3);
      expect(avecIdSimple.serviceNom, 'Nettoyage');
      expect(avecIdSimple.statut, DemandeStatut.enCours);
      expect(avecIdSimple.clientUsername, 'alice');

      final avecServiceImbrique = Demande.fromJson({
        'id': 2,
        'service': {'id': 5, 'nom': 'Jardinage'},
        'description': 'Tonte de pelouse',
        'adresse': '4 avenue Victor Hugo',
        'statut':
            'valeur_inexistante', // statut inconnu -> repli sur "nouvelle"
      });

      expect(avecServiceImbrique.serviceId, 5);
      expect(avecServiceImbrique.serviceNom, 'Jardinage');
      expect(avecServiceImbrique.statut, DemandeStatut.nouvelle);
    },
  );

  test('ServiceModel.fromJson accepte un prix numérique ou une chaîne', () {
    final depuisNombre = ServiceModel.fromJson({
      'id': 1,
      'nom': 'Plomberie',
      'description': 'Réparation de fuite',
      'prix_indicatif': 45.5,
    });
    expect(depuisNombre.prixIndicatif, '45.5');

    final depuisChaine = ServiceModel.fromJson({
      'id': 2,
      'nom': 'Électricité',
      'description': 'Installation de prise',
      'prix_indicatif': '60.00',
    });
    expect(depuisChaine.prixIndicatif, '60.00');
  });
}
