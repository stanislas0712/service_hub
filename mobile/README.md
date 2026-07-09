# ServiceHub Mobile

Application Flutter (Android) consommant l'API Django REST existante (JWT) de
la plateforme ServiceHub. Deux rôles utilisateurs : **client** (demande des
services) et **prestataire** (réalise les services).

## Sommaire

- [Architecture](#architecture)
- [Prérequis](#prérequis)
- [Configuration de l'URL de l'API](#configuration-de-lurl-de-lapi)
- [Lancement en debug](#lancement-en-debug)
- [Build de l'APK (release)](#build-de-lapk-release)
- [Générer un APK signé](#générer-un-apk-signé)
- [Comptes de démonstration](#comptes-de-démonstration)
- [Tests](#tests)
- [Captures d'écran](#captures-décran)
- [Choix techniques](#choix-techniques)

## Architecture

Structure volontairement simple et plate, sans "clean architecture" à
plusieurs couches ni génération de code :

```text
lib/
  config/       # AppConfig : URL de l'API (--dart-define + persistance)
  models/       # Modèles + parsing JSON (AppUser, ServiceModel, Demande...)
  services/     # Couche API : ApiClient (Dio + intercepteur JWT), *Api, StorageService
  providers/    # État applicatif (ChangeNotifier) : AuthProvider, ServicesProvider, DemandesProvider
  screens/      # Un dossier par domaine : auth/, client/, prestataire/, settings/
  widgets/      # Petits composants réutilisés partout (LoadingView, ErrorView, EmptyView, StatusBadge...)
  routes.dart   # Noms de routes centralisés
  app.dart      # Assemblage des dépendances (DI manuelle) + thème + routes
  main.dart     # Point d'entrée
```

La gestion d'état repose sur **provider** (ChangeNotifier), l'injection de
dépendances est faite "à la main" dans `app.dart` (pas de package de
génération de code type get_it/injectable) : chaque service est instancié une
fois et exposé via `Provider`/`ChangeNotifierProvider`.

## Prérequis

- Flutter **3.32+** (stable), testé avec Flutter 3.44.4 / Dart 3.12.2
- Un SDK Android installé (`flutter doctor` doit être vert sur la ligne
  "Android toolchain")
- Un appareil Android ou un émulateur, **ou** l'API 10.0.2.2 accessible
  depuis l'émulateur (voir plus bas)

Vérifier l'installation :

```bash
flutter doctor
```

Installer les dépendances du projet :

```bash
cd mobile
flutter pub get
```

## Configuration de l'URL de l'API

L'URL de l'API est **configurable de deux façons**, comme demandé :

### 1. À la compilation, via `--dart-define`

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api
```

Si l'argument n'est pas fourni, une valeur par défaut est utilisée :
`http://10.0.2.2:8000/api` (`10.0.2.2` est l'adresse spéciale qui, depuis
l'émulateur Android, pointe vers `localhost` de la machine hôte — pratique
pour un backend Django lancé en local avec `runserver`).

> Sur un appareil physique, remplacez `10.0.2.2` par l'adresse IP de votre
> machine sur le réseau local (ex : `http://192.168.1.20:8000/api`), ou par
> l'URL d'un serveur déployé.

### 2. Depuis l'application, via l'écran **Paramètres**

Une fois connecté, l'onglet **Paramètres** → section repliable **Avancé**
permet de saisir une nouvelle URL d'API à chaud (bouton "Enregistrer") ou de
revenir à la valeur par défaut (bouton "Réinitialiser"). Cette valeur est
persistée sur l'appareil (`shared_preferences`) et relue à chaque
redémarrage de l'app — voir `lib/config/app_config.dart`.

Ceci ne concerne que l'URL (donnée non sensible). Les jetons JWT, eux,
passent uniquement par le stockage sécurisé (voir plus bas).

## Lancement en debug

```bash
cd mobile
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api
```

Le backend Django doit être lancé au préalable (`python manage.py runserver
0.0.0.0:8000` depuis `backend/`) pour être joignable depuis l'émulateur.

## Build de l'APK (release)

```bash
cd mobile
flutter build apk --release --obfuscate --split-debug-info=build/debug-info \
  --dart-define=API_URL=https://mon-api.exemple.com/api
```

`--obfuscate` renomme les identifiants Dart (classes, méthodes) dans le
binaire livré, pour limiter la rétro-ingénierie de l'APK ;
`--split-debug-info` conserve à part les symboles nécessaires pour
déchiffrer une stack trace obfusquée en cas de crash (dossier à garder,
ne pas livrer avec l'APK).

L'APK généré se trouve ensuite dans :

```text
mobile/build/app/outputs/flutter-apk/app-release.apk
```

C'est ce fichier qu'il faut livrer/installer sur un appareil Android
(`adb install app-release.apk`, ou transfert manuel + activation de
"sources inconnues").

> Par défaut (sans configuration de signature dédiée), Flutter signe l'APK
> release avec une clé **debug** générée automatiquement : l'APK est
> installable mais ne doit pas être publié sur le Play Store en l'état.
> Voir la section suivante pour signer l'APK avec votre propre clé.

## Générer un APK signé

Pour un vrai APK signé (clé de release personnelle) :

### 1. Créer un keystore (une seule fois)

```bash
keytool -genkey -v -keystore c:/Test/brodway/mobile/upload-keystore.jks ^
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Renseignez un mot de passe et les informations demandées. **Ne commitez
jamais ce fichier `.jks` dans Git.**

### 2. Déclarer le keystore au projet

Créer `mobile/android/key.properties` (fichier à ne pas versionner) :

```properties
storePassword=<mot_de_passe_du_keystore>
keyPassword=<mot_de_passe_de_la_clé>
keyAlias=upload
storeFile=../../upload-keystore.jks
```

### 3. Référencer `key.properties` dans `android/app/build.gradle.kts`

Ajouter, avant le bloc `android { ... }` :

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

Puis, dans le bloc `android { ... }`, ajouter la configuration de signature
et la référencer depuis `buildTypes.release` :

```kotlin
android {
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}
```

### 4. Builder l'APK signé

```bash
flutter build apk --release --dart-define=API_URL=https://mon-api.exemple.com/api
```

L'APK signé est récupérable ici :

```text
mobile/build/app/outputs/flutter-apk/app-release.apk
```

Vérifier la signature (optionnel) :

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

## Comptes de démonstration

Créés côté backend via `python manage.py seed_demo` (voir
[`backend/README.md`](../backend/README.md#comptes-de-démonstration)) :

| Rôle         | Nom d'utilisateur    | Mot de passe   |
|--------------|----------------------|----------------|
| Client       | `client_demo`        | `Demo1234!`    |
| Prestataire  | `prestataire_demo`   | `Demo1234!`    |

## Tests

```bash
flutter test
```

3 tests fournis (`flutter test` → `All tests passed!`) :

- `test/models/models_test.dart` : parsing JSON de `Demande` (service en id
  simple ou en objet imbriqué, statut inconnu replié sur "nouvelle") et de
  `ServiceModel` (prix numérique ou chaîne).
- `test/widgets/login_screen_test.dart` : le formulaire de login affiche
  une erreur de validation sous chaque champ vide et n'effectue **aucun**
  appel réseau tant que le formulaire n'est pas valide.

## Captures d'écran

Aucun émulateur/appareil Android n'était connecté sur la machine ayant
servi au développement (uniquement Windows desktop et Chrome détectés par
`flutter devices`) : les captures n'ont pas pu être générées automatiquement
dans cet environnement.

Pour les générer :

```bash
flutter emulators --launch <nom_emulateur>   # ou brancher un appareil physique
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api
```

Puis, pour chaque écran (login, inscription, accueil client, création de
demande, mes demandes, détail, demandes prestataire, paramètres) :

```bash
flutter screenshot --out=screenshots/<nom_ecran>.png
```

## Choix techniques

- **provider** plutôt que Bloc/Riverpod : suffisant pour la taille de
  l'app, simple à expliquer (un `ChangeNotifier` par domaine : auth,
  services, demandes), pas de code généré.
- **dio** plutôt que `http` : un seul intercepteur centralise l'ajout du
  header `Authorization`, le rafraîchissement automatique du token sur 401
  et le rejeu de la requête d'origine (`lib/services/api_client.dart`).
- **flutter_secure_storage** pour les jetons JWT (Keystore Android /
  `EncryptedSharedPreferences`) : jamais stockés en clair, contrairement à
  `shared_preferences` utilisé uniquement pour l'URL de l'API (donnée non
  sensible).
- **Un seul écran de détail de demande** (`DemandeDetailScreen`) partagé
  entre client et prestataire : les données affichées sont identiques,
  seules les actions changent selon `AppUser.role`. Évite de dupliquer un
  écran quasi identique.
- **Un seul `DemandesProvider`** pour "Mes demandes" (client) et "Demandes
  assignées" (prestataire) : l'API `/demandes/` filtre déjà selon le rôle
  du token, un seul appel/état suffit pour les deux cas.
- **RefreshableState** (`lib/widgets/refreshable_state.dart`) : petit
  widget partagé qui gère chargement / erreur / vide / liste + pull-to-
  refresh, pour ne pas dupliquer cette logique dans les 3 écrans à liste.
- `android:usesCleartextTraffic="true"` est activé dans le manifeste pour
  permettre les tests en HTTP local (`http://10.0.2.2:8000`). **À retirer**
  (ou restreindre) si l'API de production est exposée en HTTPS uniquement,
  ce qui est recommandé pour un vrai déploiement.
