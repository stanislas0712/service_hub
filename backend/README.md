# ServiceHub — Backend

API Django REST (JWT) consommée par l'application mobile Flutter
"ServiceHub Mobile". Deux rôles : **client** (crée des demandes de
service) et **prestataire** (les prend en charge et fait progresser leur
statut).

## Sommaire

- [Architecture](#architecture)
- [Prérequis](#prérequis)
- [Installation](#installation)
- [Base de données PostgreSQL](#base-de-données-postgresql)
- [Migrations](#migrations)
- [Lancement du serveur](#lancement-du-serveur)
- [Lancement via Docker Compose](#lancement-via-docker-compose)
- [Comptes de démonstration](#comptes-de-démonstration)
- [Créer un compte administrateur](#créer-un-compte-administrateur)
- [Modèle de données](#modèle-de-données)
- [Référence de l'API](#référence-de-lapi)
- [Tests](#tests)
- [Choix techniques](#choix-techniques)

## Architecture

Une app Django par domaine métier, structure standard `startapp` (pas de
couche supplémentaire) :

```text
backend/
  config/          # settings, urls racine (préfixe /api/), wsgi/asgi
  authentication/   # Utilisateur custom (role, telephone) + JWT (register/login/refresh/me)
  service/          # Catalogue des services (lecture seule côté API)
  request/          # Demandes de service : création, liste filtrée par rôle, statut, détail
  paiement/          # Trace des paiements simulés (lié 1-1 à une Demande terminée)
```

## Prérequis

- Python 3.10+
- PostgreSQL 14+ installé et démarré localement (ou accessible en réseau)

## Installation

```bash
cd backend
python -m venv venv
# Windows :
venv\Scripts\activate
# macOS/Linux :
source venv/bin/activate

pip install -r requirements.txt
cp .env.example .env   # puis éditer .env avec vos propres valeurs
```

`.env` n'est pas versionné (voir `.gitignore`) : c'est là que vivent le
`SECRET_KEY`, le mode `DEBUG` et les identifiants de la base de données.
`config/settings.py` charge ce fichier automatiquement via `python-dotenv`
et retombe sur des valeurs de secours si `.env` est absent, pour que le
projet démarre "out of the box" en local.

## Base de données PostgreSQL

Le projet utilise PostgreSQL (voir `config/settings.py`, section
`DATABASES`, et `.env.example` pour la liste des variables). Valeurs par
défaut si aucune variable d'environnement n'est définie :

| Paramètre  | Valeur par défaut |
|------------|--------------------|
| Nom de la base | `servicehub`   |
| Utilisateur    | `admin`        |
| Hôte / Port    | `localhost` / `5432` |

Le mot de passe n'a **pas** de valeur de secours réelle par défaut :
définissez `DB_PASSWORD` dans votre `.env` (voir `.env.example`).

Si la base n'existe pas encore, la créer avec un rôle disposant du droit
`CREATEDB` (ou en tant que superutilisateur `postgres`) :

```sql
CREATE DATABASE servicehub OWNER admin;
```

Depuis PostgreSQL 15, le schéma `public` n'accorde plus automatiquement le
droit `CREATE` à tous les rôles : si l'utilisateur `admin` n'est pas
propriétaire de la base, un superutilisateur doit exécuter une fois :

```sql
GRANT ALL ON SCHEMA public TO admin;
```

## Migrations

```bash
python manage.py migrate
```

## Lancement du serveur

```bash
python manage.py runserver 0.0.0.0:8000
```

`0.0.0.0` (plutôt que `127.0.0.1`) permet à l'application mobile de joindre
l'API depuis un émulateur Android (`http://10.0.2.2:8000/api`) ou depuis un
téléphone physique sur le même réseau Wi-Fi
(`http://<IP-de-la-machine>:8000/api`).

## Lancement via Docker Compose

Alternative à l'installation manuelle : lance l'API **et** une base
PostgreSQL dédiée, sans rien installer localement (ni Python, ni
Postgres) hormis Docker.

```bash
docker compose up --build
```

Migrations appliquées automatiquement au démarrage du conteneur `web`
(voir `backend/Dockerfile`). L'API est ensuite joignable sur
`http://localhost:8000/api`. Pour créer les comptes de démonstration :

```bash
docker compose exec web python manage.py seed_demo
```

Arrêter la stack : `docker compose down` (ajouter `-v` pour supprimer
aussi les données PostgreSQL persistées dans le volume `db_data`).

> Les identifiants de la base dans `docker-compose.yml` sont indépendants
> de ceux de votre `.env` local (base Postgres différente, isolée dans un
> conteneur) : rien à synchroniser entre les deux modes de lancement.

## Comptes de démonstration

```bash
python manage.py seed_demo
```

Crée (de façon idempotente) un compte client, un compte prestataire et un
petit catalogue de services :

| Rôle | Nom d'utilisateur | Mot de passe |
|---|---|---|
| Client | `client_demo` | `Demo1234!` |
| Prestataire | `prestataire_demo` | `Demo1234!` |

## Créer un compte administrateur

Pour accéder à `/admin/` (utile pour créer des services depuis
l'interface plutôt qu'en ligne de commande) :

```bash
python manage.py createsuperuser
```

## Modèle de données

```text
User (authentication.User, étend AbstractUser Django)
  - username, password (hash Django), telephone, role (client|prestataire)

Service (service.Service)
  - nom, description, prix_indicatif

Demande (request.Demande)
  - client        → FK User (CASCADE)          [1 User -- N Demande créées]
  - prestataire   → FK User (SET_NULL, nullable) [1 User -- N Demande prises en charge]
  - service       → FK Service (PROTECT)        [1 Service -- N Demande]
  - description, adresse
  - statut        (nouvelle|en_cours|terminee|annulee)
  - date_creation (auto)

Paiement (paiement.Paiement)
  - demande → OneToOne Demande (CASCADE)        [1 Demande -- 0..1 Paiement]
  - montant, date_paiement (auto)
```

Relations en résumé : un `User` avec le rôle `client` possède plusieurs
`Demande` (`client_id`) ; un `User` avec le rôle `prestataire` peut être
assigné à plusieurs `Demande` (`prestataire_id`, nul tant qu'aucun
prestataire n'a pris en charge la demande) ; chaque `Demande` référence
un `Service` ; un `Paiement` est lié à au plus une `Demande` (simulation,
créé uniquement quand `statut == terminee`).

## Référence de l'API

Toutes les routes sont préfixées par `/api/`. Sauf mention contraire,
elles nécessitent un header `Authorization: Bearer <access_token>`.

Référence complète et à jour (tous les endpoints, corps, erreurs,
limites de débit) : [`../Doc_Api/API.md`](../Doc_Api/API.md). Aperçu
rapide de l'authentification :

| Méthode | URL | Corps | Réponse |
|---|---|---|---|
| POST | `/auth/register/` | `{username, telephone, password, role}` | Profil créé (sans mot de passe) |
| POST | `/auth/login/` | `{username, password}` | `{access, refresh}` (limité à 5/min) |
| POST | `/auth/logout/` | `{refresh}` | Blackliste le refresh token |
| POST | `/auth/refresh/` | `{refresh}` | `{access, refresh}` (rotation) |
| GET | `/auth/me/` | — | `{id, username, telephone, role}` |
| POST | `/auth/mot-de-passe-oublie/demander-code/` | `{username, telephone}` | Envoie un code par SMS (limité à 3/h) |
| POST | `/auth/mot-de-passe-oublie/confirmer/` | `{username, code, nouveau_mot_de_passe}` | Réinitialise le mot de passe |

`role` vaut `client` ou `prestataire` à l'inscription (l'API refuse
`admin` sur cet endpoint, même en appel direct). Un 3e rôle, `admin`,
existe : il voit toutes les demandes (`GET /demandes/` non filtré) et
n'est attribuable que côté serveur (`createsuperuser` ou admin Django) —
jamais via l'inscription. Le tableau de bord `/admin/` (thème Jazzmin)
liste les utilisateurs avec username, téléphone, rôle et statut
(actif/inactif) — le mot de passe n'y est plus affiché, même haché.

### Services

| Méthode | URL | Réponse |
|---|---|---|
| GET | `/services/` | Page `{count, next, previous, results: [{id, nom, description, prix_indicatif}]}` |

Aucun endpoint de création : les services sont ajoutés via `/admin/` ou le
shell Django (`manage.py shell`).

### Demandes

| Méthode | URL | Rôle | Corps | Notes |
|---|---|---|---|---|
| GET | `/demandes/` | client / prestataire | — | Filtré : le client voit ses propres demandes ; le prestataire voit celles déjà prises en charge + les "nouvelles" pas encore assignées |
| POST | `/demandes/` | client | `{service, description, adresse}` | `statut` initialisé à `nouvelle` |
| GET | `/demandes/{id}/` | client (propriétaire) / prestataire (assigné ou nouvelle libre) | — | |
| PATCH | `/demandes/{id}/statut/` | client ou prestataire | `{statut}` | Voir transitions ci-dessous |
| POST | `/demandes/{id}/paiement/` | client (propriétaire) | — | Simulation, seulement si `statut == terminee` |

Statuts : `nouvelle`, `en_cours`, `terminee`, `annulee`.

Transitions autorisées :

- **Client** : `nouvelle → annulee` uniquement, sur sa propre demande.
- **Prestataire** : `nouvelle → en_cours` (assigne automatiquement le
  prestataire courant s'il n'y en avait pas), puis `en_cours → terminee`,
  uniquement sur une demande qu'il a déjà prise en charge (ou pas encore
  assignée pour le premier passage).

Il n'existe pas d'endpoint dédié pour "assigner" un prestataire : c'est le
premier prestataire qui fait passer une demande à `en_cours` qui en
devient responsable. C'est le choix le plus simple compatible avec le
contrat d'API fourni (pas d'endpoint d'assignation prévu).

## Tests

```bash
python manage.py test
```

12 tests (`OK` attendu), couvrant les parties critiques :

- `authentication/tests.py` : inscription (rôle + téléphone persistés,
  mot de passe jamais renvoyé), connexion (jetons `access`/`refresh`),
  `/auth/me/` protégé par authentification.
- `service/tests.py` : seul un prestataire peut créer un service (403
  pour un client), catalogue protégé par authentification.
- `request/tests.py` : création d'une demande réservée au client,
  filtrage de la liste selon le rôle (un client ne voit que les
  siennes, un prestataire voit les nouvelles + les siennes), attribution
  automatique du prestataire à la prise en charge, un autre prestataire
  ne peut pas s'approprier une demande déjà prise, un client ne peut
  annuler que tant que le statut est `nouvelle`, le paiement exige le
  statut `terminee` et la propriété de la demande.

## Choix techniques

- **Utilisateur personnalisé** (`authentication.User`, `AUTH_USER_MODEL`)
  plutôt qu'un profil séparé : `role` et `telephone` sont des attributs de
  premier niveau, renvoyés directement par `/auth/me/`.
- **djangorestframework-simplejwt** : `TokenObtainPairView` /
  `TokenRefreshView` standards pour `/auth/login/` et `/auth/refresh/` —
  pas besoin de vue ou de serializer maison, le format `{access, refresh}`
  correspond déjà au contrat attendu.
- **Pagination par défaut** (`PageNumberPagination`, `PAGE_SIZE=10`) sur
  tous les endpoints de liste, pour coller au format `{count, next,
  previous, results}` attendu côté mobile.
- **Un seul provider/queryset pour les deux rôles** sur `/demandes/` :
  le filtrage se fait côté serveur selon `request.user.role`, l'app mobile
  n'a donc qu'un seul appel à faire quel que soit le rôle connecté.
- Pas de passerelle de paiement réelle : `POST /demandes/{id}/paiement/`
  enregistre juste une trace (`Paiement`) — exigence explicite du test
  ("Payer (simulation)").
