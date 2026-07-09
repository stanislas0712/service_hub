# Documentation de l'API

API REST Django (Django REST Framework + JWT). Toutes les routes sont
préfixées par `/api/` (ex. base locale : `http://localhost:8000/api`).

## Authentification

Toutes les routes, sauf `/auth/register/`, `/auth/login/`,
`/auth/refresh/` et `/auth/mot-de-passe-oublie/`, nécessitent un header :

```
Authorization: Bearer <access_token>
```

- **Access token** : durée de vie 30 minutes.
- **Refresh token** : durée de vie 7 jours, non renouvelé automatiquement
  à l'usage (`ROTATE_REFRESH_TOKENS = False`).
- Pas de blacklist de refresh token à la déconnexion (voir limites
  connues dans `ARCHITECTURE.md`) : la déconnexion est gérée côté client
  (suppression des jetons stockés).

## Pagination

Tous les endpoints de liste (`GET /services/`, `GET /demandes/`) utilisent
la pagination par défaut de DRF (`PageNumberPagination`, `PAGE_SIZE=10`) :

```json
{
  "count": 23,
  "next": "http://localhost:8000/api/services/?page=2",
  "previous": null,
  "results": [ ... ]
}
```

Paramètre de page : `?page=N`.

## Format des erreurs

- **Erreur de validation** (400) : `{"champ": ["message"]}` (format DRF
  standard, un ou plusieurs champs).
- **Non authentifié** (401) : `{"detail": "Informations d'authentification non fournies."}`
  ou jeton expiré/invalide.
- **Accès refusé** (403) : `{"detail": "message explicite"}`.
- **Introuvable** (404) : `{"detail": "Not found."}`.
- **Erreur serveur** (500) : pas de format spécifique (`DEBUG=True` en
  développement affiche la stack trace complète).

---

## Authentification (`authentication`)

### `POST /auth/register/`

Création de compte. Accès libre (`AllowAny`).

| Champ | Type | Requis | Notes |
|---|---|---|---|
| `username` | string | oui | Unique |
| `telephone` | string | oui | |
| `password` | string | oui | Validé par les validateurs Django (longueur, non trivial...) |
| `role` | string | oui | `client` ou `prestataire` uniquement — `admin` toujours refusé, même en appel direct |

**Réponse** `201 Created` :

```json
{ "username": "awa", "telephone": "0700000001", "role": "client" }
```

(Le mot de passe n'est jamais renvoyé.)

### `POST /auth/login/`

Vue maison (pas le `TokenObtainPairView` standard de SimpleJWT) : renvoie
un message distinct selon la cause de l'échec, plutôt qu'un message
générique.

**Corps** : `{"username": "...", "password": "..."}`

**Réponse** `200 OK` : `{"access": "...", "refresh": "..."}`

**Erreurs** `401` :

- `{"detail": "Utilisateur non trouvé sur la plateforme."}` — aucun compte avec ce nom d'utilisateur.
- `{"detail": "Mot de passe incorrect."}` — compte trouvé, mauvais mot de passe.
- `{"detail": "Ce compte est désactivé."}` — compte existant mais `is_active = False`.

### `POST /auth/refresh/`

Vue standard `TokenRefreshView` (SimpleJWT).

**Corps** : `{"refresh": "..."}`

**Réponse** `200 OK` : `{"access": "..."}`

### `GET /auth/me/`

Profil de l'utilisateur authentifié.

**Réponse** `200 OK` :

```json
{ "id": 3, "username": "awa", "telephone": "0700000001", "role": "client" }
```

### `PATCH /auth/me/`

Modification du profil (`username` et/ou `telephone`, tous deux
optionnels — mise à jour partielle).

**Corps** : `{"username"?: "...", "telephone"?: "..."}`

**Réponse** `200 OK` : profil mis à jour (même forme que `GET /auth/me/`).

### `DELETE /auth/me/`

Suppression définitive du compte de l'utilisateur authentifié.

**Réponse** `204 No Content`.

Les demandes du compte supprimé sont supprimées en cascade s'il était
client, ou détachées (`prestataire = null`) s'il était prestataire (voir
`Doc_Api/MODELE_DONNEES.md`).

### `POST /auth/change-password/`

**Corps** :

```json
{ "ancien_mot_de_passe": "...", "nouveau_mot_de_passe": "..." }
```

**Réponse** `200 OK` : `{"detail": "Mot de passe mis à jour."}`

**Erreur** `400` si l'ancien mot de passe est incorrect, ou si le nouveau
ne passe pas les validateurs Django.

### `POST /auth/mot-de-passe-oublie/`

Réinitialisation du mot de passe sans authentification. Accès libre
(`AllowAny`) : l'identité est vérifiée par la correspondance
`username` + `telephone` (pas de passerelle SMS/OTP réelle dans le
périmètre du test — même logique de simulation que le paiement mobile
money).

**Corps** :

```json
{ "username": "awa", "telephone": "0700000001", "nouveau_mot_de_passe": "..." }
```

**Réponse** `200 OK` : `{"detail": "Mot de passe réinitialisé avec succès."}`

**Erreur** `400` si aucun compte ne correspond à ce couple
username/téléphone, ou si le nouveau mot de passe ne passe pas les
validateurs Django.

---

## Services (`service`)

### `GET /services/`

Catalogue des services, paginé. Accessible aux deux rôles (client et
prestataire).

**Paramètres de requête** :

| Paramètre | Effet |
|---|---|
| `page` | Numéro de page |
| `q` | Filtre par nom de service (`icontains`, insensible à la casse) |

**Réponse** `200 OK` (page de résultats) :

```json
{ "id": 1, "nom": "Plomberie", "description": "Réparation de fuite...", "prix_indicatif": "60.00" }
```

### `POST /services/`

Ajout d'un service au catalogue. **Ouvert aux deux rôles** : un client
peut créer le service qu'il recherche s'il n'existe pas encore, pour
ensuite créer sa demande dessus.

**Corps** :

```json
{ "nom": "Peinture", "description": "Peinture intérieure", "prix_indicatif": "80.00" }
```

**Réponse** `201 Created` : le service créé (même forme).

### `GET /services/{id}/`

Détail d'un service. Accessible aux deux rôles.

### `PATCH /services/{id}/` (ou `PUT`)

Modification d'un service existant. **Réservé au prestataire (et à
l'admin)** — un client peut créer un service manquant mais ne modifie
pas ceux déjà enregistrés, cette gestion revient au prestataire.

**Corps** : un ou plusieurs champs parmi `nom`, `description`,
`prix_indicatif`.

**Réponse** `200 OK` : service mis à jour.

**Erreur** `403` : `{"detail": "Seuls les prestataires peuvent modifier un service."}`

---

## Demandes (`request`)

### `GET /demandes/`

Liste filtrée **selon le rôle de l'utilisateur connecté** :

| Rôle | Demandes visibles |
|---|---|
| Client | Uniquement les siennes (`client = utilisateur`) |
| Prestataire | Celles déjà prises en charge (`prestataire = utilisateur`) **+** les nouvelles pas encore assignées (`statut = nouvelle`, `prestataire = null`) — pour pouvoir les "récupérer" |
| Admin | Toutes, sans filtre |

**Paramètres de requête** :

| Paramètre | Effet |
|---|---|
| `page` | Numéro de page |
| `statut` | Filtre exact (`nouvelle`, `en_cours`, `terminee`, `annulee`) |
| `q` | Recherche texte libre sur `service.nom`, `description`, `adresse` |

**Réponse** `200 OK` (page de résultats) :

```json
{
  "id": 12,
  "service": 1,
  "service_nom": "Plomberie",
  "service_prix": "60.00",
  "description": "Fuite sous l'évier de la cuisine",
  "adresse": "Cocody, Rue des Jardins 12, Abidjan",
  "statut": "en_cours",
  "client_username": "awa",
  "prestataire_username": "koffi",
  "date_creation": "2026-07-06T14:00:00Z",
  "paye": false
}
```

`prestataire_username` vaut `null` tant qu'aucun prestataire n'a pris en
charge la demande. `paye` est calculé (existence d'un `Paiement` lié),
pas stocké sur la demande elle-même.

### `POST /demandes/`

Création d'une demande. **Réservé au client** (`403` sinon).

**Corps** :

```json
{ "service": 1, "description": "Fuite sous l'évier...", "adresse": "Cocody, Rue des Jardins 12, Abidjan" }
```

`statut` est toujours initialisé à `nouvelle`, `client` est déduit du
jeton (pas besoin de le fournir).

**Réponse** `201 Created` : la demande créée (même forme que `GET`).

### `GET /demandes/{id}/`

Détail d'une demande. Autorisé si l'utilisateur est admin, le client
propriétaire, le prestataire assigné, ou un prestataire consultant une
demande encore libre (`nouvelle`, sans prestataire). `403` sinon.

### `PATCH /demandes/{id}/statut/`

Changement de statut, règles différentes selon le rôle appelant.

**Corps** : `{"statut": "en_cours"}` (une des 4 valeurs valides).

| Rôle | Transitions autorisées | Effet de bord |
|---|---|---|
| Client | `nouvelle → annulee` uniquement, sur sa propre demande | — |
| Prestataire | `nouvelle → en_cours`, puis `en_cours → terminee` | Le passage à `en_cours` assigne automatiquement le prestataire courant si la demande n'en avait pas encore |

**Erreurs** :

- `400` : statut invalide, ou transition non autorisée pour le rôle
  (ex. `{"detail": "Transition impossible de 'nouvelle' vers 'terminee'."}`).
- `403` : demande déjà prise en charge par un autre prestataire, ou
  demande n'appartenant pas au client appelant.

**Réponse** `200 OK` : la demande mise à jour (même forme que `GET`).

### `POST /demandes/{id}/paiement/`

Simulation de paiement. **Réservé au client propriétaire** de la
demande, uniquement si `statut == terminee`, et une seule fois par
demande.

**Corps** : aucun (le montant est repris de `service.prix_indicatif` au
moment du paiement ; le choix de l'opérateur mobile money côté app est
une simulation purement visuelle, non transmis à l'API).

**Réponse** `200 OK` :

```json
{ "detail": "Paiement simulé effectué avec succès.", "montant": "60.00" }
```

**Erreurs** `400` :

- `{"detail": "Le paiement n'est possible que pour une demande terminée."}`
- `{"detail": "Cette demande a déjà été payée."}`

**Erreur** `403` : `{"detail": "Cette demande ne vous appartient pas."}`

---

## Récapitulatif des endpoints

| Méthode | URL | Rôle requis |
|---|---|---|
| POST | `/auth/register/` | Public |
| POST | `/auth/login/` | Public |
| POST | `/auth/refresh/` | Public (refresh token valide) |
| GET | `/auth/me/` | Authentifié |
| PATCH | `/auth/me/` | Authentifié |
| DELETE | `/auth/me/` | Authentifié |
| POST | `/auth/change-password/` | Authentifié |
| POST | `/auth/mot-de-passe-oublie/` | Public |
| GET | `/services/` | Authentifié |
| POST | `/services/` | Authentifié (client ou prestataire) |
| GET | `/services/{id}/` | Authentifié |
| PATCH | `/services/{id}/` | Prestataire ou admin |
| GET | `/demandes/` | Authentifié (liste filtrée par rôle) |
| POST | `/demandes/` | Client |
| GET | `/demandes/{id}/` | Authentifié (accès selon rôle/propriété) |
| PATCH | `/demandes/{id}/statut/` | Client ou prestataire (règles différentes) |
| POST | `/demandes/{id}/paiement/` | Client propriétaire |

En plus de cette API REST consommée par l'app mobile, l'interface
`/admin/` (Django admin, thème Jazzmin) reste disponible pour le rôle
admin : gestion des utilisateurs (nom, téléphone, mot de passe haché,
rôle, statut actif/inactif) et des services sans passer par un endpoint
dédié.
