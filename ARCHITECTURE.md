# ServiceHub — Note d'architecture

Note courte, synthétique, pour le test technique. Détails complets :
[`mobile/ARCHITECTURE.md`](mobile/ARCHITECTURE.md) (app Flutter) et
[`backend/README.md`](backend/README.md) (API Django : modèle de données,
endpoints).

## Choix de stack

- **Mobile : Flutter** (Dart, null-safety). Choisi pour un rendu Material 3
  fidèle sur Android avec un seul code natif, et un écosystème mature
  (`dio`, `provider`, `flutter_secure_storage`) suffisant pour ce
  périmètre sans package lourd ni génération de code.
- **Backend : Django + Django REST Framework**. Choisi pour l'ORM, le
  système d'auth/permissions intégré, l'admin auto-généré (utile pour
  gérer les services sans écran dédié côté mobile), et
  `djangorestframework-simplejwt` pour le JWT clé en main.
- **Base de données : PostgreSQL** (SQLite aurait suffi pour un MVP, mais
  Postgres était disponible localement et se rapproche d'un contexte de
  déploiement réel).

## Organisation du projet

```text
service_hub/
├── backend/     # API Django REST (voir backend/README.md)
└── mobile/      # App Flutter (voir mobile/README.md + mobile/ARCHITECTURE.md)
```

Deux projets indépendants dans un seul dépôt Git (mono-repo), reliés
uniquement par un contrat HTTP/JSON (voir le tableau dans
`backend/README.md`). Chacun a son propre gestionnaire de dépendances
(`requirements.txt` / `pubspec.yaml`) et peut être développé, testé et
déployé séparément.

Architecture en couches simples des deux côtés (pas de "clean
architecture" à tiroirs : le projet est trop petit pour que la séparation
en profite) :

- **Mobile** : Écran → Provider (état) → Api (réseau) → ApiClient
  (Dio + JWT) → Backend. Détail complet dans `mobile/ARCHITECTURE.md`.
- **Backend** : Vue DRF → Serializer (validation/forme) → Modèle Django
  (ORM). Une app Django par domaine (`authentication`, `service`,
  `request`, `paiement`).

## Gestion des rôles et de la sécurité

- Deux rôles (`client`, `prestataire`) portés par un champ `role` sur le
  modèle `User` (pas de table de permissions séparée : suffisant pour
  deux rôles fixes).
- **Le contrôle d'accès est appliqué côté serveur**, pas seulement dans
  l'UI mobile : chaque vue Django vérifie `request.user.role` avant
  d'autoriser une action (ex. seul un prestataire peut `POST /services/`
  ou faire progresser le statut d'une demande ; seul le client
  propriétaire peut l'annuler ou la payer). L'app mobile n'affiche les
  bons boutons que par confort UX — elle ne fait aucune vérification de
  sécurité elle-même, elle relaie simplement l'erreur 403 si l'action
  n'est pas autorisée.
- Une demande n'est pas assignée explicitement à un prestataire : le
  premier prestataire qui fait passer son statut de `nouvelle` à
  `en_cours` en devient responsable (`prestataire_id` renseigné à ce
  moment-là). Choix pragmatique en l'absence d'un endpoint dédié dans le
  périmètre demandé.

## Stockage du jeton (JWT)

- **Access token + refresh token** (SimpleJWT), stockés sur l'appareil
  via `flutter_secure_storage` — chiffré par l'Android Keystore
  (`EncryptedSharedPreferences`), jamais en clair. C'est l'exigence
  explicite du test ("jeton stocké de façon sécurisée, pas en clair").
- Un intercepteur Dio unique (`ApiClient`) ajoute le header
  `Authorization` sur chaque requête, et **rafraîchit automatiquement**
  l'access token expiré (401) avant de rejouer la requête d'origine. Si
  le refresh échoue (refresh token expiré/invalide), la session est
  fermée et l'utilisateur renvoyé à l'écran de connexion.
- Côté serveur, les refresh tokens sont suivis en base
  (`rest_framework_simplejwt.token_blacklist`) : ils tournent à chaque
  rafraîchissement (`ROTATE_REFRESH_TOKENS`) et sont blacklistés à la
  déconnexion (`POST /auth/logout/`) ainsi qu'à tout changement ou
  réinitialisation de mot de passe — un jeton intercepté ne survit pas
  à l'action qui a motivé sa révocation. Les access tokens restent
  stateless (signature HMAC, 30 min) : leur révocation individuelle
  n'est pas possible avant expiration, seul le refresh qui les
  renouvelle peut être coupé.

## Limites connues

- **Historique de statut non persisté** : l'écran de détail affiche un
  historique reconstruit à partir du statut courant et de la date de
  création (pas de table d'événements en base). Un changement de statut
  n'enregistre pas de timestamp dédié.
- **Attribution automatique du prestataire** (premier arrivé) plutôt
  qu'un vrai flux de mise en relation/matching.
- **Pas de tests end-to-end automatisés** de l'app mobile contre un vrai
  backend (les tests mobile sont unitaires/widget ; le backend a été
  validé manuellement endpoint par endpoint en plus des tests
  automatisés — voir `backend/request/tests.py` et
  `mobile/test/`).
- **Pas de HTTPS entre le téléphone et le backend** : l'API tourne en
  HTTP sur le réseau Wi-Fi local (voir `mobile/README.md`), et
  `android:usesCleartextTraffic="true"` reste nécessaire tant qu'aucun
  certificat n'est disponible pour l'IP du poste de développement. Les
  en-têtes `SECURE_SSL_REDIRECT`/HSTS sont déjà en place côté Django
  (actifs dès que `DEBUG=False`), à activer conjointement avec un vrai
  certificat pour un déploiement réel.
- **Mode hors-ligne en lecture seule** : `CacheService` (mobile) garde en
  local, via `flutter_secure_storage`, la dernière liste de
  services/demandes chargée avec succès (sans recherche/filtre actif) et
  l'affiche avec un bandeau "Hors ligne" si le réseau tombe. Aucune
  création/modification n'est possible hors-ligne : pas de file
  d'actions à resynchroniser (choix assumé, voir ci-dessous).

## Évolutions futures possibles

- Historique d'événements dédié (table `HistoriqueStatut`) pour un suivi
  fidèle plutôt que reconstruit.
- Blacklist des refresh tokens à la déconnexion
  (`rest_framework_simplejwt.token_blacklist`).
- Notifications (locales au minimum) sur changement de statut.
- Mode hors-ligne en écriture : file d'actions locale (créer une demande,
  changer un statut) rejouée automatiquement au retour du réseau, avec
  gestion des conflits — actuellement le cache local n'est qu'en lecture.

## Docker Compose et intégration continue

- `docker-compose.yml` (racine) lance l'API et une base PostgreSQL dédiée
  en une commande (`docker compose up --build`), migrations appliquées
  automatiquement — voir `backend/README.md#lancement-via-docker-compose`.
- `.github/workflows/ci.yml` : à chaque push/PR sur `main`, exécute en
  parallèle les tests backend (`manage.py test` contre un vrai Postgres
  éphémère) et mobile (`flutter analyze`, `dart format --set-exit-if-changed`,
  `flutter test`).
