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
- [Créer un compte administrateur](#créer-un-compte-administrateur)
- [Référence de l'API](#référence-de-lapi)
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
```

## Base de données PostgreSQL

Le projet utilise PostgreSQL (voir `config/settings.py`, section
`DATABASES`). Par défaut :

| Paramètre  | Valeur par défaut |
|------------|--------------------|
| Nom de la base | `servicehub`   |
| Utilisateur    | `admin`        |
| Mot de passe   | `Stanislas@07` |
| Hôte / Port    | `localhost` / `5432` |

Ces valeurs peuvent être surchargées par variables d'environnement
(`DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`) sans toucher au
code — utile pour un déploiement où les identifiants diffèrent.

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

## Créer un compte administrateur

Pour accéder à `/admin/` (utile pour créer des services depuis
l'interface plutôt qu'en ligne de commande) :

```bash
python manage.py createsuperuser
```

## Référence de l'API

Toutes les routes sont préfixées par `/api/`. Sauf mention contraire,
elles nécessitent un header `Authorization: Bearer <access_token>`.

### Authentification

| Méthode | URL | Corps | Réponse |
|---|---|---|---|
| POST | `/auth/register/` | `{username, telephone, password, role}` | Profil créé (sans mot de passe) |
| POST | `/auth/login/` | `{username, password}` | `{access, refresh}` |
| POST | `/auth/refresh/` | `{refresh}` | `{access}` |
| GET | `/auth/me/` | — | `{id, username, telephone, role}` |

`role` vaut `client` ou `prestataire`.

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
