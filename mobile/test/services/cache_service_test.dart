// Test unitaire : le cache local doit restituer fidèlement une liste de
// services sauvegardée, avec une date de sauvegarde associée.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicehub_mobile/models/service_model.dart';
import 'package:servicehub_mobile/services/cache_service.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test(
    'sauvegarde puis recharge une liste de services à l\'identique',
    () async {
      final cache = CacheService();
      final services = [
        ServiceModel(
          id: 1,
          nom: 'Plomberie',
          description: 'Réparation',
          prixIndicatif: '5000',
        ),
        ServiceModel(
          id: 2,
          nom: 'Ménage',
          description: 'Nettoyage',
          prixIndicatif: '3000',
        ),
      ];

      expect(await cache.chargerListe('cache_test'), isNull);

      await cache.sauvegarderListe(
        'cache_test',
        services.map((s) => s.toJson()).toList(),
      );

      final donnees = await cache.chargerListe('cache_test');
      final recharges = donnees!.map(ServiceModel.fromJson).toList();

      expect(recharges.length, 2);
      expect(recharges[0].nom, 'Plomberie');
      expect(recharges[1].prixIndicatif, '3000');
      expect(await cache.dateSauvegarde('cache_test'), isNotNull);
    },
  );
}
