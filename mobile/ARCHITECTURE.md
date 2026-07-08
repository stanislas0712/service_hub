# ServiceHub Mobile — Architecture & fonctionnement

Ce document complète le [README.md](README.md) (installation, build, tests) :
il explique **comment le code est organisé et comment l'application
fonctionne en interne**, couche par couche.

## Sommaire

- [Vue d'ensemble](#vue-densemble)
- [Arborescence complète](#arborescence-complète)
- [Flux de données](#flux-de-données)
- [Couche modèles (`models/`)](#couche-modèles-models)
- [Couche API (`services/`)](#couche-api-services)
- [Authentification JWT en détail](#authentification-jwt-en-détail)
- [Couche état (`providers/`)](#couche-état-providers)
- [Navigation (`routes.dart`, `app.dart`)](#navigation-routesdart-appdart)
- [Écrans (`screens/`)](#écrans-screens)
- [Widgets partagés (`widgets/`)](#widgets-partagés-widgets)
- [Thème (`theme/`)](#thème-theme)
- [Internationalisation (`l10n/`)](#internationalisation-l10n)
- [Tests](#tests)
- [Contrat avec le backend](#contrat-avec-le-backend)

## Vue d'ensemble

L'application suit une architecture **en couches simples**, sans "clean
architecture" à la Uncle Bob (pas de use cases/repositories/entities
séparés) : le projet est petit, une séparation plus fine ajouterait de
l'indirection sans bénéfice réel. La règle suivie est plutôt :

```text
Écran (UI)  →  Provider (état)  →  Api (réseau)  →  ApiClient (Dio + JWT)  →  Backend Django
     ↑              │
     └──────────────┘
   notifyListeners() déclenche le rebuild de l'écran qui écoute
```

- **Un écran** ne parle jamais directement à Dio : il passe toujours par
  un `Provider` (état partagé, écouté par plusieurs écrans) ou, pour une
  action ponctuelle propre à un seul écran (créer une demande, changer un
  mot de passe), directement par une classe `*Api` récupérée via
  `context.read<...>()`.
- **Un provider** (`ChangeNotifier`) détient l'état (liste, statut de
  chargement, message d'erreur) et expose des méthodes `async` que les
  écrans appellent. Il ne connaît rien de l'UI.
- **Une classe `*Api`** (ex. `DemandesApi`) ne fait qu'un aller-retour
  HTTP + parsing JSON → modèle. Aucune logique métier dedans.
- **`ApiClient`** est le seul endroit qui connaît Dio : c'est lui qui
  gère l'URL de base, le header `Authorization`, et le rafraîchissement
  automatique du token.

L'injection de dépendances est faite **à la main** dans `app.dart`
(pas de `get_it`/`injectable`) : chaque objet (config, stockage, client
API, services) est créé une seule fois dans `_ServiceHubAppState.initState()`
et distribué à l'arbre de widgets via `MultiProvider`.

## Arborescence complète

```text
lib/
├── main.dart                        # Point d'entrée : runApp(ServiceHubApp())
├── app.dart                         # Construction des dépendances + MaterialApp + thème + routes
├── routes.dart                      # Constantes de noms de routes
│
├── config/
│   └── app_config.dart              # URL de l'API (--dart-define + persistance SharedPreferences)
│
├── l10n/
│   └── app_strings.dart             # Traductions FR/EN (classe Strings, sans codegen)
│
├── theme/
│   ├── app_theme.dart               # ColorScheme Material 3 (clair/sombre) + couleurs de statut
│   ├── format_utils.dart            # Formatage de dates ("10 juil. 2026") et temps relatif ("il y a 5 min")
│   └── service_icons.dart           # Icône déduite du nom d'un service (mots-clés)
│
├── models/
│   ├── app_user.dart                # Utilisateur (id, username, telephone, role)
│   ├── service_model.dart           # Service (id, nom, description, prix_indicatif)
│   ├── demande.dart                 # Demande + enum DemandeStatut (nouvelle/en_cours/terminee/annulee)
│   └── paginated_response.dart      # Enveloppe générique {count, next, previous, results}
│
├── services/                        # Couche réseau (aucune logique d'état ici)
│   ├── storage_service.dart         # Wrapper flutter_secure_storage (jetons JWT)
│   ├── api_client.dart              # Dio + intercepteur JWT (auth header + refresh auto)
│   ├── api_exception.dart           # Traduit une DioException en message lisible
│   ├── auth_service.dart            # register/login/me/updateProfile/changePassword/deleteAccount/logout
│   ├── services_api.dart            # fetchServices / creerService
│   └── demandes_api.dart            # fetchDemandes/fetchDemande/creerDemande/changerStatut/payer
│
├── providers/                       # État observable (ChangeNotifier), écouté par les écrans
│   ├── auth_provider.dart           # Session utilisateur (connexion, inscription, profil, mot de passe...)
│   ├── services_provider.dart       # Liste des services (chargement/erreur/vide + création)
│   ├── demandes_provider.dart       # Liste des demandes (partagée client ET prestataire)
│   ├── theme_provider.dart          # Thème choisi (clair/sombre/système), persisté
│   └── locale_provider.dart         # Langue choisie (FR/EN), persistée
│
├── screens/
│   ├── splash_screen.dart           # Vérifie la session existante puis redirige
│   ├── demande_detail_screen.dart   # Détail + historique + actions (partagé client/prestataire)
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   ├── client/
│   │   ├── client_home_screen.dart      # Coquille à 3 onglets (Services/Mes demandes/Paramètres)
│   │   ├── services_tab.dart            # Catalogue en grille
│   │   ├── my_demandes_tab.dart         # Historique des demandes du client
│   │   └── create_demande_screen.dart   # Formulaire de création (service pré-sélectionné)
│   ├── prestataire/
│   │   ├── prestataire_home_screen.dart     # Coquille à 3 onglets (Services/Demandes/Paramètres)
│   │   ├── prestataire_services_tab.dart    # Catalogue + bouton "Ajouter"
│   │   ├── create_service_screen.dart       # Formulaire de création de service
│   │   └── prestataire_demandes_tab.dart    # Demandes assignées + disponibles
│   └── settings/
│       ├── settings_screen.dart         # Profil, sécurité, apparence, langue, compte
│       ├── edit_profile_screen.dart     # Modifier username/téléphone
│       └── change_password_screen.dart  # Changer le mot de passe
│
└── widgets/                         # Petits composants réutilisés par plusieurs écrans
    ├── loading_view.dart            # Spinner centré
    ├── error_view.dart              # Message d'erreur + bouton "Réessayer"
    ├── empty_view.dart              # Message illustré pour une liste vide
    ├── refreshable_state.dart       # Combine les 3 ci-dessus + pull-to-refresh
    ├── status_badge.dart            # Badge coloré (statut d'une demande)
    └── segmented_selector.dart      # Sélecteur en pilule (thème, langue)
```

## Flux de données

Exemple concret : **le client crée une demande**.

1. `ServicesTab` affiche la grille (alimentée par `ServicesProvider`).
2. Tap sur une carte → `Navigator.pushNamed(AppRoutes.createDemande,
   arguments: service)` — le service choisi voyage dans les arguments de
   la route (voir `app.dart` → `_genererRoute`).
3. `CreateDemandeScreen` affiche un formulaire (description, adresse).
   À la soumission, l'écran appelle **directement**
   `context.read<DemandesApi>().creerDemande(...)` (pas besoin de passer
   par un provider ici : c'est une action ponctuelle, propre à cet
   écran, qui ne doit pas notifier plusieurs autres écrans).
4. `DemandesApi.creerDemande` envoie `POST /demandes/` via `ApiClient.dio`
   et parse la réponse JSON en `Demande`.
5. En cas de succès, l'écran déclenche
   `context.read<DemandesProvider>().rafraichir()` pour que l'onglet
   "Mes demandes" soit à jour au retour, puis `Navigator.pop()`.
6. En cas d'erreur réseau, `ApiException` (traduite depuis la
   `DioException`) est affichée directement dans le formulaire.

Exemple de flux **basé sur un provider partagé** : la liste des
demandes. `DemandesProvider` est unique et partagé entre l'onglet client
"Mes demandes" et l'onglet prestataire "Demandes assignées" — c'est
l'API qui filtre déjà les résultats selon le rôle du token (voir
`backend/request/views.py`), donc un seul provider suffit des deux
côtés : pas besoin de dupliquer la logique de chargement/erreur/vide.

## Couche modèles (`models/`)

Modèles immuables avec un constructeur `fromJson` défensif :

- `Demande.fromJson` gère le champ `service` qu'il soit renvoyé comme un
  simple id (`3`) ou un objet imbriqué (`{id: 3, nom: "Plomberie"}`),
  selon le serializer utilisé côté Django.
- `DemandeStatut` est un `enum` avec une extension `DemandeStatutX` qui
  fournit : `valeurApi` (conversion vers/depuis la chaîne Django,
  ex. `en_cours`) et `suivant` (statut suivant dans le cycle
  `nouvelle → en_cours → terminee`, utilisé pour le bouton de
  progression côté prestataire). **Le libellé affiché** n'est pas stocké
  dans le modèle : il est obtenu via `Strings.statusLabel(statut)` pour
  rester traduisible (voir [Internationalisation](#internationalisation-l10n)).
- `PaginatedResponse<T>` est générique : elle sait parser aussi bien
  `{count, next, previous, results}` (pagination DRF activée) qu'une
  simple liste JSON (repli si la pagination était désactivée).

## Couche API (`services/`)

Chaque classe `*Api` encapsule un sous-ensemble de l'API REST et ne fait
que : construire la requête, l'envoyer via `apiClient.dio`, parser la
réponse, et convertir toute `DioException` en `ApiException` (message
déjà lisible pour l'utilisateur, voir `api_exception.dart`).

`StorageService` encapsule `flutter_secure_storage` : les jetons JWT
sont chiffrés via le Keystore Android (`EncryptedSharedPreferences`),
jamais écrits en clair — contrairement à `AppConfig`, qui persiste l'URL
de l'API (donnée non sensible) via `SharedPreferences` classique.

## Authentification JWT en détail

Le cœur du système est l'intercepteur unique de `ApiClient` (voir
`services/api_client.dart`) :

```text
Chaque requête sortante
  → si ce n'est pas /auth/login|register|refresh :
      ajoute "Authorization: Bearer <access_token>" (lu depuis le stockage sécurisé)

Si la réponse est 401 (token expiré) :
  → tente un refresh (POST /auth/refresh/ avec le refresh_token, via un
    Dio "nu" sans intercepteur, pour éviter toute boucle infinie)
  → succès : sauvegarde le nouvel access_token, rejoue la requête d'origine
  → échec : efface les jetons et appelle ApiClient.onSessionExpired
            (branché sur AuthProvider.sessionExpiree dans app.dart)
            → l'écran actif renvoie l'utilisateur vers /login
```

`AuthProvider` orchestre le cycle de vie de la session :

- `verifierSessionExistante()` — appelée par `SplashScreen` au
  démarrage : si des jetons existent déjà, tente `GET /auth/me/` pour
  rester connecté sans redemander le mot de passe.
- `connecter()` / `inscrire()` — mettent à jour `chargement`/`erreur`
  puis `utilisateur`, consommés par les écrans via `context.watch`.
- `modifierProfil()` / `changerMotDePasse()` / `supprimerCompte()` —
  CRUD du profil (voir `backend/authentication/views.py` pour les
  endpoints `PATCH`/`DELETE /auth/me/` et `POST /auth/change-password/`).
- `sessionExpiree()` — appelée uniquement par `ApiClient` (jamais par un
  écran), ferme la session sans appel réseau supplémentaire.

## Couche état (`providers/`)

Chaque provider suit le même patron :

```dart
enum ChargementEtat { initial, chargement, succes, erreur }

class XxxProvider extends ChangeNotifier {
  ChargementEtat etat = ChargementEtat.initial;
  List<...> items = [];
  String? messageErreur;

  Future<void> charger() async { ... notifyListeners() aux étapes clés ... }
  Future<void> rafraichir() => charger(); // pull-to-refresh
}
```

Les écrans traduisent cet état en widget via `RefreshableState` (voir
plus bas), qui gère automatiquement les 4 cas : chargement, erreur,
liste vide, liste garnie.

`ThemeProvider` et `LocaleProvider` suivent un patron plus simple (une
seule valeur, pas de liste) : ils chargent la préférence sauvegardée au
démarrage (`charger()`) et la persistent à chaque changement
(`changer(...)`), via `SharedPreferences`.

## Navigation (`routes.dart`, `app.dart`)

Routage **nommé et centralisé** : `AppRoutes` définit les constantes de
chemin, et `_ServiceHubAppState._genererRoute` (dans `app.dart`) est le
seul endroit qui construit les `MaterialPageRoute` correspondantes — y
compris pour les deux routes paramétrées (`createDemande` reçoit un
`ServiceModel`, `demandeDetail` reçoit un `int` id) via
`RouteSettings.arguments`.

Les écrans internes à un onglet (modifier profil, changer mot de passe,
créer un service) n'ont pas de route nommée : ils sont poussés
directement via `Navigator.push(MaterialPageRoute(builder: ...))` depuis
l'écran Paramètres, car ils ne sont accessibles que depuis cet unique
point d'entrée (pas besoin de les retrouver par un nom global).

Redirection après connexion/inscription : le rôle de l'utilisateur
(`AppUser.estClient` / `estPrestataire`) détermine si l'on arrive sur
`ClientHomeScreen` ou `PrestataireHomeScreen`.

## Écrans (`screens/`)

Chaque espace (client/prestataire) a une **coquille de navigation**
(`ClientHomeScreen`, `PrestataireHomeScreen`) : un `Scaffold` avec un
`IndexedStack` (préserve l'état de chaque onglet sans le recharger à
chaque tap) et un `NavigationBar` Material 3 (indicateur en pilule
natif autour de l'icône active, configuré dans `AppTheme`).

`DemandeDetailScreen` est **partagé** entre les deux rôles : les
données affichées sont identiques (description, adresse, historique de
statut), seules les actions en bas d'écran changent selon
`AppUser.role` — évite de dupliquer un écran presque identique.

## Widgets partagés (`widgets/`)

`RefreshableState` est le widget le plus réutilisé (3 écrans à liste) :
il prend en paramètres l'état courant (`enChargement`, `erreur`,
`estVide`) et un constructeur de liste, et gère lui-même le
`RefreshIndicator` — y compris pour les états sans liste (chargement,
erreur, vide), où il force un contenu scrollable pour que le geste de
pull-to-refresh reste toujours disponible.

`StatusBadge` lit la couleur exacte du statut via
`StatusColors.of(statut, Theme.of(context).brightness)` (voir
`theme/app_theme.dart`) et le libellé traduit via
`LocaleProvider.s.statusLabel(statut)`.

## Thème (`theme/`)

`AppTheme.light()` / `AppTheme.dark()` définissent un `ColorScheme`
Material 3 complet avec des valeurs hexadécimales précises (pas de
`ColorScheme.fromSeed`, pour un rendu pixel-fidèle à la maquette de
design fournie) : primary, secondary, tertiary, error, surfaces
(`surfaceContainer` à `surfaceContainerHighest`), outline, etc.

`StatusColors.of(statut, brightness)` fournit un triplet
(fond/texte/pastille) par statut de demande, distinct en clair et en
sombre — utilisé uniquement par `StatusBadge`.

Le thème actif (`ThemeMode.light/dark/system`) est piloté par
`ThemeProvider` et appliqué via `MaterialApp.themeMode` dans `app.dart`.

## Internationalisation (`l10n/`)

Pas de package `flutter_localizations`/génération de code ARB : une
classe `Strings` toute simple, avec un getter par chaîne et un booléen
interne `_fr` qui bascule entre les deux traductions :

```dart
class Strings {
  final AppLocale locale;
  const Strings(this.locale);
  bool get _fr => locale == AppLocale.fr;
  String get signIn => _fr ? 'Se connecter' : 'Sign in';
  ...
}
```

Chaque écran lit `context.watch<LocaleProvider>().s` puis utilise
`s.signIn`, `s.requiredField`, etc. Changer de langue dans Paramètres
appelle `LocaleProvider.changer(...)`, qui notifie tous les écrans
abonnés (rebuild immédiat, sans redémarrage de l'app) et persiste le
choix.

## Tests

```text
test/
├── models/models_test.dart        # Parsing JSON (Demande, ServiceModel) — 2 tests
└── widgets/login_screen_test.dart # Validation du formulaire de login — 1 test
```

Les tests de modèles vérifient le parsing défensif (service en id
simple vs objet imbriqué, statut inconnu replié sur "nouvelle", prix en
nombre vs chaîne). Le test de widget vérifie que soumettre le
formulaire de login vide affiche une erreur sous chaque champ **sans**
déclencher d'appel réseau (`authProvider.chargement` reste `false`).

## Contrat avec le backend

Résumé rapide (détails complets et exemples dans
[`backend/README.md`](../backend/README.md)) :

| Domaine | Endpoints | Fichier Flutter correspondant |
|---|---|---|
| Auth | `POST /auth/register/`, `POST /auth/login/`, `POST /auth/refresh/`, `GET/PATCH/DELETE /auth/me/`, `POST /auth/change-password/` | `services/auth_service.dart` |
| Services | `GET /services/`, `POST /services/` (prestataire) | `services/services_api.dart` |
| Demandes | `GET/POST /demandes/`, `GET /demandes/{id}/`, `PATCH /demandes/{id}/statut/`, `POST /demandes/{id}/paiement/` | `services/demandes_api.dart` |

L'API applique elle-même les règles de permission par rôle (un client
ne voit que ses demandes, un prestataire voit les nouvelles + les
siennes, seul un prestataire peut créer un service, etc.) : côté
mobile, on ne fait **aucune vérification de rôle avant d'appeler l'API**
— on affiche simplement le message d'erreur renvoyé (403) si l'action
n'est pas autorisée. La seule logique de rôle côté app sert à
**afficher les bons boutons/écrans**, pas à sécuriser quoi que ce soit
(la sécurité réelle est côté serveur).
