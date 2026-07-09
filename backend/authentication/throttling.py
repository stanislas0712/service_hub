from rest_framework.throttling import AnonRateThrottle


class LoginRateThrottle(AnonRateThrottle):
    """Limite les tentatives de connexion (voir DEFAULT_THROTTLE_RATES)."""

    scope = 'login'


class MotDePasseOublieRateThrottle(AnonRateThrottle):
    """Limite les tentatives de réinitialisation de mot de passe."""

    scope = 'mot_de_passe_oublie'
