from rest_framework_simplejwt.token_blacklist.models import BlacklistedToken, OutstandingToken


def revoquer_tous_les_jetons(utilisateur):
    """Blackliste tous les refresh tokens déjà émis pour cet utilisateur.

    Appelé après un changement ou une réinitialisation de mot de passe :
    si le mot de passe a changé parce qu'un jeton avait fuité, l'accès de
    l'attaquant est immédiatement coupé plutôt que de rester valide
    jusqu'à l'expiration naturelle du jeton (jusqu'à 7 jours)."""

    for token in OutstandingToken.objects.filter(user=utilisateur):
        BlacklistedToken.objects.get_or_create(token=token)
