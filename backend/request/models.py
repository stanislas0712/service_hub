from django.conf import settings
from django.db import models

from service.models import Service


class Demande(models.Model):
    """Une demande de service faite par un client, éventuellement prise en
    charge par un prestataire.

    Le prestataire n'est pas choisi explicitement par le client : le premier
    prestataire qui fait passer le statut de "nouvelle" à "en_cours" devient
    automatiquement celui assigné à la demande (voir DemandeStatutView).
    """

    class Statut(models.TextChoices):
        NOUVELLE = 'nouvelle', 'Nouvelle'
        EN_COURS = 'en_cours', 'En cours'
        TERMINEE = 'terminee', 'Terminée'
        ANNULEE = 'annulee', 'Annulée'

    client = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='demandes_client',
    )
    prestataire = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='demandes_prestataire',
    )
    service = models.ForeignKey(Service, on_delete=models.PROTECT, related_name='demandes')
    description = models.TextField()
    adresse = models.CharField(max_length=255)
    statut = models.CharField(max_length=20, choices=Statut.choices, default=Statut.NOUVELLE)
    date_creation = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-date_creation']

    def __str__(self):
        return f'Demande #{self.pk} ({self.statut})'
