import '../models/demande.dart';

/// Langues supportées par l'application.
enum AppLocale { fr, en }

/// Traductions de l'application : une classe simple à deux langues,
/// sans génération de code ni package d'internationalisation lourd —
/// suffisant pour la taille de l'app et facile à faire évoluer.
class Strings {
  final AppLocale locale;
  const Strings(this.locale);

  bool get _fr => locale == AppLocale.fr;

  // Générique
  String get appName => 'ServiceHub';
  String get retry => _fr ? 'Réessayer' : 'Try again';
  String get cancel => _fr ? 'Annuler' : 'Cancel';
  String get confirm => _fr ? 'Confirmer' : 'Confirm';
  String get save => _fr ? 'Enregistrer' : 'Save';
  String get back => _fr ? 'Retour' : 'Back';
  String get requiredField =>
      _fr ? 'Ce champ est requis' : 'This field is required';

  // Connexion
  String get loginSubtitle => _fr
      ? 'Vos services de proximité, en confiance.'
      : 'Trusted local services, made simple.';
  String get username => _fr ? "Nom d'utilisateur" : 'Username';
  String get password => _fr ? 'Mot de passe' : 'Password';
  String get signIn => _fr ? 'Se connecter' : 'Sign in';
  String get or => _fr ? 'ou' : 'or';
  String get noAccountYet => _fr
      ? "Pas encore de compte ? S'inscrire"
      : "Don't have an account? Sign up";
  String get forgotPassword =>
      _fr ? 'Mot de passe oublié ?' : 'Forgot password?';
  String get forgotPasswordTitle =>
      _fr ? 'Mot de passe oublié' : 'Forgot password';
  String get forgotPasswordHelper => _fr
      ? "Indiquez votre nom d'utilisateur et votre numéro de téléphone : un code de vérification vous sera envoyé par SMS."
      : "Enter your username and phone number: we'll send you a verification code by SMS.";
  String get sendResetCode => _fr ? 'Envoyer le code' : 'Send code';
  String get resetCodeSentHelper => _fr
      ? 'Un code à 6 chiffres a été envoyé par SMS. Saisissez-le avec votre nouveau mot de passe.'
      : 'A 6-digit code was sent by SMS. Enter it along with your new password.';
  String get resetCode => _fr ? 'Code reçu par SMS' : 'Code received by SMS';
  String get resendCode => _fr ? 'Renvoyer le code' : 'Resend code';
  String resendCodeIn(int secondes) =>
      _fr ? 'Renvoyer le code (${secondes}s)' : 'Resend code (${secondes}s)';
  String demoCodeSnackbar(String code) => _fr
      ? 'Pas de SMS réel dans cette démo — code : $code'
      : 'No real SMS in this demo — code: $code';
  String get resetPassword =>
      _fr ? 'Réinitialiser le mot de passe' : 'Reset password';
  String get passwordResetSuccess => _fr
      ? 'Mot de passe réinitialisé avec succès.'
      : 'Password reset successfully.';

  // Inscription
  String get registerTitle => _fr ? 'Inscription' : 'Sign up';
  String get telephone => _fr ? 'Téléphone' : 'Phone number';
  String get passwordMinLength =>
      _fr ? 'Minimum 8 caractères' : 'At least 8 characters';
  String get role => _fr ? 'Rôle' : 'Role';
  String get roleClient => _fr ? 'Client' : 'Client';
  String get roleClientSub =>
      _fr ? 'Je souhaite demander des services' : 'I want to request services';
  String get rolePrestataire => _fr ? 'Prestataire' : 'Provider';
  String get rolePrestataireSub =>
      _fr ? 'Je souhaite réaliser des services' : 'I want to perform services';
  String get signUp => _fr ? "S'inscrire" : 'Sign up';
  String get accountCreated =>
      _fr ? 'Compte créé avec succès.' : 'Account created successfully.';

  // Accueil client / services
  String get hello => _fr ? 'Bonjour' : 'Hello';
  String get availableServices =>
      _fr ? 'Services disponibles' : 'Available services';
  String get from => _fr ? 'dès' : 'from';
  String get newRequest => _fr ? 'Nouvelle demande' : 'New request';
  String get noServiceYet => _fr
      ? 'Aucun service disponible pour le moment.'
      : 'No service available yet.';
  String get noServiceYetProvider => _fr
      ? "Aucun service pour le moment.\nAjoutez-en un avec le bouton ci-dessous."
      : 'No service yet.\nAdd one with the button below.';

  // Mes demandes / missions
  String get myRequests => _fr ? 'Mes demandes' : 'My requests';
  String get assignedRequests =>
      _fr ? 'Demandes assignées' : 'Assigned requests';
  String get noRequestClient => _fr
      ? "Vous n'avez pas encore de demande.\nRendez-vous dans Services pour en créer une."
      : "You don't have any request yet.\nGo to Services to create one.";
  String get noRequestProvider => _fr
      ? 'Aucune demande ne vous est assignée pour le moment.'
      : 'No request is assigned to you yet.';
  String get connectionError => _fr ? 'Connexion impossible' : "Can't connect";

  // Statuts
  String get statusNouvelle => _fr ? 'Nouvelle' : 'New';
  String get statusEnCours => _fr ? 'En cours' : 'In progress';
  String get statusTerminee => _fr ? 'Terminée' : 'Completed';
  String get statusAnnulee => _fr ? 'Annulée' : 'Cancelled';
  String get filterAll => _fr ? 'Toutes' : 'All';
  String get searchServiceHint =>
      _fr ? 'Rechercher un service…' : 'Search a service…';
  String get searchRequestHint =>
      _fr ? 'Rechercher une demande…' : 'Search a request…';
  String get noSearchResults => _fr
      ? 'Aucun résultat pour cette recherche.'
      : 'No results for this search.';
  String get offlineCachedData =>
      _fr ? 'Hors ligne — données en cache du' : 'Offline — cached data from';
  String get offlineSessionCached => _fr
      ? 'Hors ligne — session restaurée depuis le cache. Certaines actions nécessitent une connexion.'
      : 'Offline — session restored from cache. Some actions require a connection.';

  String statusLabel(DemandeStatut statut) {
    switch (statut) {
      case DemandeStatut.nouvelle:
        return statusNouvelle;
      case DemandeStatut.enCours:
        return statusEnCours;
      case DemandeStatut.terminee:
        return statusTerminee;
      case DemandeStatut.annulee:
        return statusAnnulee;
    }
  }

  // Création de demande
  String get createRequestTitle => _fr ? 'Nouvelle demande' : 'New request';
  String get description => _fr ? 'Description' : 'Description';
  String get descriptionHint =>
      _fr ? 'Décrivez votre besoin…' : 'Describe what you need…';
  String get address => _fr ? 'Adresse' : 'Address';
  String get createRequestHelper => _fr
      ? 'Un prestataire vous contactera après validation.'
      : 'A provider will contact you after review.';
  String get createRequestSubmit => _fr ? 'Envoyer la demande' : 'Send request';
  String get requestSentSuccess =>
      _fr ? 'Demande envoyée avec succès.' : 'Request sent successfully.';

  // Détail demande
  String get requestDetailTitle =>
      _fr ? 'Détail de la demande' : 'Request detail';
  String get detailDescription => _fr ? 'Description' : 'Description';
  String get detailAddress => _fr ? 'Adresse' : 'Address';
  String get detailClient => _fr ? 'Client' : 'Client';
  String get detailProvider => _fr ? 'Prestataire' : 'Provider';
  String get history => _fr ? 'Historique' : 'History';
  String get historyCreated => _fr ? 'Demande créée' : 'Request created';
  String get historyInProgress =>
      _fr ? 'Intervention en cours' : 'Intervention in progress';
  String get historyDone => _fr ? 'Prestation terminée' : 'Service completed';
  String get historyCancelled => _fr ? 'Demande annulée' : 'Request cancelled';
  String get cancelRequest => _fr ? 'Annuler la demande' : 'Cancel request';
  String get cancelRequestDialogTitle =>
      _fr ? 'Annuler cette demande ?' : 'Cancel this request?';
  String get cancelRequestDialogBody => _fr
      ? 'Voulez-vous vraiment annuler cette demande ?'
      : 'Do you really want to cancel this request?';
  String get payNow => _fr ? 'Payer (simulation)' : 'Pay (simulation)';
  String get paidLabel => _fr ? 'Payé' : 'Paid';
  String get paymentTitle =>
      _fr ? 'Paiement (simulation)' : 'Payment (simulation)';
  String get amountToPay => _fr ? 'Montant à payer' : 'Amount to pay';
  String get selectPaymentMethod =>
      _fr ? 'Choisissez votre moyen de paiement' : 'Choose your payment method';
  String get validatePayment =>
      _fr ? 'Valider le paiement' : 'Validate payment';
  String get selectOperatorRequired => _fr
      ? 'Sélectionnez un opérateur pour continuer.'
      : 'Select an operator to continue.';
  String get paySuccess =>
      _fr ? 'Paiement simulé effectué.' : 'Simulated payment completed.';
  String progressTo(String statut) =>
      _fr ? 'Passer à : $statut' : 'Move to: $statut';
  String get progressDialogTitle =>
      _fr ? 'Faire progresser la demande' : 'Progress the request';
  String progressDialogBody(String de, String vers) => _fr
      ? 'Passer le statut de "$de" à "$vers" ?'
      : 'Change status from "$de" to "$vers"?';

  // Paramètres
  String get settingsTitle => _fr ? 'Paramètres' : 'Settings';
  String get profile => _fr ? 'Profil' : 'Profile';
  String get editProfile => _fr ? 'Modifier le profil' : 'Edit profile';
  String get profileUpdated => _fr ? 'Profil mis à jour.' : 'Profile updated.';
  String get security => _fr ? 'Sécurité' : 'Security';
  String get changePassword =>
      _fr ? 'Changer le mot de passe' : 'Change password';
  String get currentPassword =>
      _fr ? 'Mot de passe actuel' : 'Current password';
  String get newPassword => _fr ? 'Nouveau mot de passe' : 'New password';
  String get confirmNewPassword =>
      _fr ? 'Confirmer le nouveau mot de passe' : 'Confirm new password';
  String get passwordsDontMatch =>
      _fr ? 'Les mots de passe ne correspondent pas' : 'Passwords do not match';
  String get passwordUpdated =>
      _fr ? 'Mot de passe mis à jour.' : 'Password updated.';
  String get appearance => _fr ? 'Apparence' : 'Appearance';
  String get theme => _fr ? 'Thème' : 'Theme';
  String get themeLight => _fr ? 'Clair' : 'Light';
  String get themeDark => _fr ? 'Sombre' : 'Dark';
  String get themeSystem => _fr ? 'Système' : 'System';
  String get language => _fr ? 'Langue' : 'Language';
  String get account => _fr ? 'Compte' : 'Account';
  String get logout => _fr ? 'Se déconnecter' : 'Sign out';
  String get logoutDialogTitle => _fr ? 'Déconnexion' : 'Sign out';
  String get logoutDialogBody => _fr
      ? 'Voulez-vous vraiment vous déconnecter ?'
      : 'Do you really want to sign out?';
  String get deleteAccount =>
      _fr ? 'Supprimer mon compte' : 'Delete my account';
  String get deleteAccountDialogTitle =>
      _fr ? 'Supprimer mon compte' : 'Delete my account';
  String get deleteAccountDialogBody => _fr
      ? 'Cette action est irréversible : toutes vos données seront supprimées. Continuer ?'
      : 'This action is irreversible: all your data will be deleted. Continue?';
  String get delete => _fr ? 'Supprimer' : 'Delete';
  String get advanced => _fr ? 'Avancé' : 'Advanced';
  String get apiUrl => _fr ? "URL de l'API" : 'API URL';
  String get apiUrlInvalid => _fr
      ? "L'URL doit commencer par http:// ou https://"
      : 'The URL must start with http:// or https://';
  String get apiUrlSaved =>
      _fr ? "URL de l'API mise à jour." : 'API URL updated.';
  String get reset => _fr ? 'Réinitialiser' : 'Reset';

  // Prestataire — services
  String get services => _fr ? 'Services' : 'Services';
  String get addService => _fr ? 'Ajouter' : 'Add';
  String get newServiceTitle => _fr ? 'Nouveau service' : 'New service';
  String get serviceName => _fr ? 'Nom du service' : 'Service name';
  String get servicePrice =>
      _fr ? 'Prix indicatif (FCFA)' : 'Indicative price (FCFA)';
  String get invalidAmount => _fr ? 'Montant invalide' : 'Invalid amount';
  String get addServiceSubmit => _fr ? 'Ajouter le service' : 'Add service';
  String get serviceAdded =>
      _fr ? 'Service ajouté avec succès.' : 'Service added successfully.';
  String get serviceNotFound =>
      _fr ? 'Vous ne trouvez pas votre service ?' : "Can't find your service?";
  String get createServiceClient =>
      _fr ? 'Créer un service' : 'Create a service';
  String get editServiceTitle => _fr ? 'Modifier le service' : 'Edit service';
  String get editServiceSubmit =>
      _fr ? 'Enregistrer les modifications' : 'Save changes';
  String get serviceUpdated =>
      _fr ? 'Service mis à jour avec succès.' : 'Service updated successfully.';

  // Navigation
  String get navServices => _fr ? 'Services' : 'Services';
  String get navRequests => _fr ? 'Mes demandes' : 'My requests';
  String get navMissions => _fr ? 'Demandes' : 'Requests';
  String get navSettings => _fr ? 'Paramètres' : 'Settings';
}
