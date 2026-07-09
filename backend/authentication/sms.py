import logging

logger = logging.getLogger('authentication.sms')


def envoyer_sms(telephone, message):
    """Point d'intégration pour un vrai fournisseur SMS (Twilio, Orange
    SMS API...), hors périmètre de ce test technique. En attendant, le
    message est simplement journalisé côté serveur — suffisant pour
    valider le flux de bout en bout sans dépendance externe payante."""

    logger.info('SMS vers %s : %s', telephone, message)
