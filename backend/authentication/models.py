from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    """Utilisateur de la plateforme ServiceHub.

    Deux rôles possibles, qui déterminent les permissions sur les
    demandes (voir l'app "request") : un client crée des demandes, un
    prestataire les prend en charge et fait progresser leur statut.
    """

    class Role(models.TextChoices):
        CLIENT = 'client', 'Client'
        PRESTATAIRE = 'prestataire', 'Prestataire'

    role = models.CharField(max_length=20, choices=Role.choices, default=Role.CLIENT)
    telephone = models.CharField(max_length=20)

    @property
    def est_client(self):
        return self.role == self.Role.CLIENT

    @property
    def est_prestataire(self):
        return self.role == self.Role.PRESTATAIRE
