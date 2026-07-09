// Test widget : le formulaire de login doit afficher une erreur de
// validation sur chaque champ vide, sans effectuer d'appel réseau.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:servicehub_mobile/config/app_config.dart';
import 'package:servicehub_mobile/providers/auth_provider.dart';
import 'package:servicehub_mobile/providers/locale_provider.dart';
import 'package:servicehub_mobile/screens/auth/login_screen.dart';
import 'package:servicehub_mobile/services/api_client.dart';
import 'package:servicehub_mobile/services/auth_service.dart';
import 'package:servicehub_mobile/services/cache_service.dart';
import 'package:servicehub_mobile/services/storage_service.dart';

void main() {
  testWidgets(
    'affiche une erreur sous chaque champ vide au lieu de se connecter',
    (tester) async {
      final storage = StorageService();
      final apiClient = ApiClient(config: AppConfig(), storage: storage);
      final authProvider = AuthProvider(
        authService: AuthService(apiClient: apiClient, storage: storage),
        storage: storage,
        cache: CacheService(),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<LocaleProvider>.value(
              value: LocaleProvider(),
            ),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      // Les deux champs sont vides : on tape directement sur "Se connecter".
      await tester.tap(find.text('Se connecter'));
      await tester.pump();

      expect(find.text('Ce champ est requis'), findsNWidgets(2));
      // La validation a bloqué la soumission avant tout appel réseau.
      expect(authProvider.chargement, isFalse);
    },
  );
}
