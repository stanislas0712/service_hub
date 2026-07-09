# Modèle de données

Quatre modèles Django, un par app (`authentication`, `service`, `request`,
`paiement`). Base PostgreSQL, clés primaires auto-incrémentées standard
(`id`).

## Vue d'ensemble des relations

```text
User (authentication)
 │ 1
 │
 │── N ── Demande.client        (CASCADE)   un client crée plusieurs demandes
 │── N ── Demande.prestataire   (SET_NULL)  un prestataire prend en charge plusieurs demandes

Service (service)
 │ 1
 └── N ── Demande.service        (PROTECT)  un service est utilisé par plusieurs demandes

Demande (request)
 │ 1
 └── 0..1 ── Paiement.demande    (CASCADE, OneToOne) une demande a au plus un paiement
```

## `User` (app `authentication`, `AUTH_USER_MODEL`)

Étend `AbstractUser` de Django (hérite donc de `password` déjà hashé,
`is_active`, `date_joined`, etc.).

| Champ        | Type                              | Contraintes / notes |
|--------------|-----------------------------------|----------------------|
| `id`         | `AutoField`                       | Clé primaire |
| `username`   | `CharField`                       | Unique (hérité d'`AbstractUser`) |
| `password`   | `CharField`                       | Toujours hashé (PBKDF2), jamais renvoyé par l'API |
| `telephone`  | `CharField(max_length=20)`        | Remplace l'email comme identifiant de contact |
| `role`       | `CharField`, choix : `client` \| `prestataire` \| `admin` | Défaut `client`. `admin` non attribuable via l'API (voir `RegisterSerializer`), uniquement côté serveur |
| `is_active`  | `BooleanField` (hérité)           | Utilisé pour le statut affiché dans `/admin/` |

Propriétés Python (non stockées, dérivées de `role`) : `est_client`,
`est_prestataire`, `est_admin`.

## `CodeReinitialisation` (app `authentication`)

Code à usage unique pour la réinitialisation de mot de passe (voir
`Doc_Api/API.md`, section `/auth/mot-de-passe-oublie/`).

| Champ         | Type                                  | Contraintes / notes |
|---------------|----------------------------------------|----------------------|
| `id`          | `AutoField`                            | Clé primaire |
| `utilisateur` | `ForeignKey(User, on_delete=CASCADE)`   | `related_name='codes_reinitialisation'` |
| `code`        | `CharField(max_length=6)`              | 6 chiffres, généré aléatoirement (`secrets.randbelow`) |
| `cree_le`     | `DateTimeField(auto_now_add=True)`     | |
| `expire_le`   | `DateTimeField`                        | `cree_le` + 10 minutes |
| `utilise`     | `BooleanField`                         | Défaut `False` ; passe à `True` après une confirmation réussie, empêchant tout rejeu du même code |

## `Service` (app `service`)

Catalogue des services proposés (ex. Plomberie, Ménage...).

| Champ             | Type                                | Contraintes / notes |
|-------------------|--------------------------------------|----------------------|
| `id`              | `AutoField`                          | Clé primaire |
| `nom`             | `CharField(max_length=120)`           | |
| `description`     | `TextField`                           | Optionnel (`blank=True`) |
| `prix_indicatif`  | `DecimalField(max_digits=8, decimal_places=2)` | Prix de référence en FCFA affiché côté mobile |

Pas de champ liant le service à son créateur : n'importe quel
utilisateur authentifié peut en créer un (client comme prestataire),
mais seul un prestataire (ou l'admin) peut en modifier un déjà existant
— cette règle est appliquée dans la vue, pas dans le modèle (voir
`Doc_Api/API.md`).

## `Demande` (app `request`)

Une demande de service faite par un client, éventuellement prise en
charge par un prestataire.

| Champ            | Type                                       | Contraintes / notes |
|-------------------|--------------------------------------------|----------------------|
| `id`              | `AutoField`                                | Clé primaire |
| `client`          | `ForeignKey(User, on_delete=CASCADE)`       | `related_name='demandes_client'` — supprimé si le client est supprimé |
| `prestataire`     | `ForeignKey(User, on_delete=SET_NULL, null=True, blank=True)` | `related_name='demandes_prestataire'` — passe à `null` si le prestataire est supprimé, la demande n'est pas perdue |
| `service`         | `ForeignKey(Service, on_delete=PROTECT)`   | `related_name='demandes'` — un service utilisé dans au moins une demande ne peut pas être supprimé |
| `description`     | `TextField`                                | Renseignée par le client à la création |
| `adresse`         | `CharField(max_length=255)`                | |
| `statut`          | `CharField`, choix : `nouvelle` \| `en_cours` \| `terminee` \| `annulee` | Défaut `nouvelle` |
| `date_creation`   | `DateTimeField(auto_now_add=True)`         | Immuable |

Tri par défaut : `-date_creation` (les plus récentes en premier).

Aucune table d'historique dédiée : l'affichage "historique de statut"
côté mobile est reconstruit à partir du statut courant et de
`date_creation`, pas de timestamp par transition (voir limites connues
dans `ARCHITECTURE.md`).

Le prestataire n'est jamais choisi explicitement par le client : c'est
le premier prestataire qui fait passer le statut de `nouvelle` à
`en_cours` qui devient responsable de la demande (`prestataire` renseigné
à ce moment-là par la vue, voir `Doc_Api/API.md`).

## `Paiement` (app `paiement`)

Trace d'un paiement simulé (aucune passerelle de paiement réelle
intégrée — exigence du test : "Payer (simulation)").

| Champ            | Type                                        | Contraintes / notes |
|-------------------|---------------------------------------------|----------------------|
| `id`              | `AutoField`                                 | Clé primaire |
| `demande`         | `OneToOneField(Demande, on_delete=CASCADE)` | `related_name='paiement'` — une demande a au plus un paiement |
| `montant`         | `DecimalField(max_digits=8, decimal_places=2)` | Copié depuis `demande.service.prix_indicatif` au moment du paiement |
| `date_paiement`   | `DateTimeField(auto_now_add=True)`          | Immuable |

Le choix de l'opérateur mobile money (Orange Money, Moov Money, Telecel
Money, Wave) présenté côté app est une simulation purement visuelle : il
n'est pas transmis à l'API et n'est pas stocké — l'endpoint de paiement
ne prend aucun corps de requête (voir `Doc_Api/API.md`).

## Cardinalités en résumé

| Relation | Cardinalité | Comportement à la suppression |
|---|---|---|
| `User` (client) → `Demande` | 1 → N | `CASCADE` : les demandes du client sont supprimées avec lui |
| `User` (prestataire) → `Demande` | 1 → N | `SET_NULL` : la demande redevient non assignée |
| `Service` → `Demande` | 1 → N | `PROTECT` : impossible de supprimer un service référencé par une demande |
| `Demande` → `Paiement` | 1 → 0..1 | `CASCADE` : le paiement est supprimé avec la demande |
