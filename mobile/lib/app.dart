import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'models/service_model.dart';
import 'providers/auth_provider.dart';
import 'providers/demandes_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/services_provider.dart';
import 'providers/theme_provider.dart';
import 'routes.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/client/client_home_screen.dart';
import 'screens/client/create_demande_screen.dart';
import 'screens/demande_detail_screen.dart';
import 'screens/prestataire/prestataire_home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/cache_service.dart';
import 'services/demandes_api.dart';
import 'services/services_api.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

/// Widget racine de l'application.
///
/// La construction des dépendances (config, stockage sécurisé, client
/// Dio, services d'API) est faite ici "à la main", sans package de
/// génération de code (injection de dépendances volontairement simple) :
/// chaque objet est créé une seule fois puis exposé via Provider.
class ServiceHubApp extends StatefulWidget {
  const ServiceHubApp({super.key});

  @override
  State<ServiceHubApp> createState() => _ServiceHubAppState();
}

class _ServiceHubAppState extends State<ServiceHubApp> {
  late final AppConfig _appConfig;
  late final StorageService _storageService;
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final ServicesApi _servicesApi;
  late final DemandesApi _demandesApi;
  late final CacheService _cacheService;
  late final AuthProvider _authProvider;
  late final ThemeProvider _themeProvider;
  late final LocaleProvider _localeProvider;

  @override
  void initState() {
    super.initState();
    _appConfig = AppConfig();
    _storageService = StorageService();
    _apiClient = ApiClient(config: _appConfig, storage: _storageService);
    _authService = AuthService(apiClient: _apiClient, storage: _storageService);
    _servicesApi = ServicesApi(_apiClient);
    _demandesApi = DemandesApi(_apiClient);
    _cacheService = CacheService();
    _authProvider = AuthProvider(
      authService: _authService,
      storage: _storageService,
      cache: _cacheService,
    );
    _themeProvider = ThemeProvider();
    _themeProvider.charger();
    _localeProvider = LocaleProvider();
    _localeProvider.charger();

    // Si le refresh token échoue au milieu d'une requête, l'ApiClient
    // prévient l'AuthProvider pour fermer la session côté UI.
    _apiClient.onSessionExpired = _authProvider.sessionExpiree;
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _appConfig),
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _themeProvider),
        ChangeNotifierProvider.value(value: _localeProvider),
        ChangeNotifierProvider(
          create: (_) => ServicesProvider(_servicesApi, _cacheService),
        ),
        ChangeNotifierProvider(
          create: (_) => DemandesProvider(_demandesApi, _cacheService),
        ),
        Provider.value(value: _demandesApi),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) => MaterialApp(
          title: 'ServiceHub Mobile',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeProvider.mode,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: _genererRoute,
        ),
      ),
    );
  }

  /// Routage nommé centralisé. Les routes paramétrées (création de
  /// demande, détail d'une demande) reçoivent leurs arguments via
  /// [RouteSettings.arguments].
  Route<dynamic> _genererRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case AppRoutes.register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case AppRoutes.clientHome:
        return MaterialPageRoute(builder: (_) => const ClientHomeScreen());
      case AppRoutes.prestataireHome:
        return MaterialPageRoute(builder: (_) => const PrestataireHomeScreen());
      case AppRoutes.createDemande:
        final service = settings.arguments as ServiceModel;
        return MaterialPageRoute(
          builder: (_) => CreateDemandeScreen(service: service),
        );
      case AppRoutes.demandeDetail:
        final id = settings.arguments as int;
        return MaterialPageRoute(
          builder: (_) => DemandeDetailScreen(demandeId: id),
        );
      default:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
    }
  }
}
