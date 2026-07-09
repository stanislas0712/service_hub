# ServiceHub Mobile

Application de mise en relation entre clients et prestataires de services
de proximité (plomberie, ménage, jardinage...). Un **client** crée une
demande de service, n'importe quel **prestataire** peut la prendre en
charge et faire progresser son statut jusqu'au paiement (simulation
mobile money). Un troisième rôle, **admin**, voit toutes les demandes
sans restriction et gère les utilisateurs depuis l'interface
d'administration Django.

> **Important** : le téléphone (ou l'émulateur) et le PC qui héberge le
> backend doivent être sur le **même réseau Wi-Fi**. L'app mobile parle
> à l'API via l'IP Wi-Fi du PC (pas `localhost`) : sans ça, la connexion,
> le chargement des services et tout le reste ne fonctionneront pas.
> le mode hors ligne ne permet pas de faire le CRUD des differentes requetes
Projet composé de deux parties indépendantes dans ce dépôt :

```text
brodway/
├── backend/   API Django REST (JWT) — voir backend/README.md
└── mobile/    Application Flutter (Android) — voir mobile/README.md
```

Pour les choix techniques, l'architecture détaillée et les limites
connues : [`ARCHITECTURE.md`](ARCHITECTURE.md) (vue d'ensemble),
[`mobile/ARCHITECTURE.md`](mobile/ARCHITECTURE.md) (app Flutter) et
[`backend/README.md`](backend/README.md) (modèle de données, référence
API complète).

## Sommaire

- [Prérequis](#prérequis)
- [Installation](#installation)
- [Lancement du backend](#lancement-du-backend)
- [Lancement / installation de l'application mobile](#lancement--installation-de-lapplication-mobile)
- [Comptes de démonstration](#comptes-de-démonstration)
- [Tests](#tests)
- [Pour aller plus loin](#pour-aller-plus-loin)

## Prérequis

### Backend

- Python 3.10+
- PostgreSQL 14+ installé et démarré localement (ou accessible en réseau)
- *Alternative* : Docker + Docker Compose (aucune installation locale de
  Python/PostgreSQL nécessaire, voir plus bas)

### Mobile

- Flutter 3.32+ (stable) — `flutter doctor` doit être vert sur la ligne
  "Android toolchain"
- Un appareil Android physique ou un émulateur
- Le téléphone et le PC hébergeant le backend doivent être sur le
  **même réseau Wi-Fi** pour qu'un APK installé puisse joindre l'API
  sans câble ni tunnel ADB (voir plus bas)

## Installation

```bash
git clone <url-du-dépôt>
cd brodway
```

Backend :

```bash
cd backend
python -m venv venv
venv\Scripts\activate          # Windows
source venv/bin/activate       # macOS/Linux

pip install -r requirements.txt
cp .env.example .env           # puis éditer .env (SECRET_KEY, DB_PASSWORD...)
```

`.env` n'est pas versionné : c'est là que vivent le `SECRET_KEY`, le mode
`DEBUG` et les identifiants PostgreSQL. Détails et création de la base
dans [`backend/README.md`](backend/README.md#base-de-données-postgresql).

```bash
python manage.py migrate
```

Mobile :

```bash
cd mobile
flutter pub get
```

## Lancement du backend

Option A — en local :

```bash
cd backend
python manage.py runserver 0.0.0.0:8000
```

`0.0.0.0` (plutôt que `127.0.0.1`) permet à l'app mobile de joindre l'API
depuis un émulateur (`http://10.0.2.2:8000/api`) ou depuis un téléphone
physique sur le même Wi-Fi (`http://<IP-du-PC>:8000/api`).

Option B — via Docker Compose (backend + PostgreSQL, sans rien installer
localement à part Docker) :

```bash
docker compose up --build
```

L'API est alors joignable sur `http://localhost:8000/api`, migrations
appliquées automatiquement. Détails : [`backend/README.md`](backend/README.md#lancement-via-docker-compose).

## Lancement / installation de l'application mobile

En mode développement (hot reload, appareil branché ou émulateur) :

```bash
cd mobile
flutter run --dart-define=API_URL=http://10.0.2.2:8000/api
```

Remplacer `10.0.2.2` (émulateur uniquement) par l'IP Wi-Fi du PC pour un
appareil physique, ex. `http://192.168.1.20:8000/api`.

En APK autonome (installation sans câble ni `flutter run`, comme pour une
présentation/démo) :

```bash
flutter build apk --release --dart-define=API_URL=http://<IP-Wi-Fi-du-PC>:8000/api
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

L'URL de l'API est aussi modifiable **depuis l'app elle-même**, sans
rebuild : onglet Paramètres → section "Avancé". Utile si l'IP du PC
change (autre réseau, autre salle) — voir
[`mobile/README.md`](mobile/README.md#configuration-de-lurl-de-lapi).

> Le téléphone doit être sur le même réseau Wi-Fi que le PC qui héberge
> le backend pour que l'app fonctionne une fois installée (connexion,
> chargement des services...). Sans réseau joignable, l'app reste
> utilisable en lecture seule grâce au cache local de la dernière
> session (voir "Mode hors ligne" dans `ARCHITECTURE.md`).

## Comptes de démonstration

Créés (de façon idempotente) via une commande de gestion Django :

```bash
cd backend
python manage.py seed_demo
# ou, avec Docker Compose :
docker compose exec web python manage.py seed_demo
```

| Rôle         | Nom d'utilisateur    | Mot de passe   |
|--------------|----------------------|----------------|
| Client       | `client_demo`        | `Demo1234!`    |
| Prestataire  | `prestataire_demo`   | `Demo1234!`    |

Un catalogue de services de base est créé en même temps. Le rôle
**admin** n'est jamais proposé à l'inscription ni au seed : il se crée
uniquement côté serveur, avec :

```bash
python manage.py createsuperuser
```

puis en modifiant son `role` en `admin` depuis `/admin/` (ou le shell
Django). Côté API, ce rôle voit toutes les demandes sans filtre
(`GET /demandes/`) ; la liste des utilisateurs (nom, téléphone, mot de
passe haché, rôle, statut) n'est visible que dans l'interface `/admin/`
Django (thème Jazzmin), pas dans l'app mobile.

## Tests

```bash
# Backend
cd backend && python manage.py test

# Mobile
cd mobile && flutter test
```

## Pour aller plus loin

- [`ARCHITECTURE.md`](ARCHITECTURE.md) — choix de stack, gestion des
  rôles/sécurité, stockage du jeton JWT, limites connues, Docker/CI.
- [`Doc_Api/MODELE_DONNEES.md`](Doc_Api/MODELE_DONNEES.md) — tables et
  relations du modèle de données.
- [`Doc_Api/API.md`](Doc_Api/API.md) — référence complète des endpoints
  de l'API (méthode, rôle requis, corps, réponses, erreurs).
- [`backend/README.md`](backend/README.md) — installation, migrations,
  choix techniques backend.
- [`mobile/README.md`](mobile/README.md) — build APK signé, structure
  du code Flutter, choix techniques mobile.
- [`mobile/ARCHITECTURE.md`](mobile/ARCHITECTURE.md) — détail de
  l'architecture de l'app (écrans, providers, services).
