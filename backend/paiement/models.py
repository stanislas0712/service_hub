from django.db import models

from request.models import Demande


class Paiement(models.Model):
    """Trace d'un paiement simulé pour une demande terminée.

    Aucune passerelle de paiement réelle n'est intégrée (exigence du test :
    "Payer (simulation)") : ce modèle sert uniquement à enregistrer qu'un
    paiement a eu lieu pour une demande donnée.
    """

    demande = models.OneToOneField(Demande, on_delete=models.CASCADE, related_name='paiement')
    montant = models.DecimalField(max_digits=8, decimal_places=2)
    date_paiement = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f'Paiement de {self.montant} pour la demande #{self.demande_id}'
