from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    """Utilisateur de la plateforme ServiceHub.

    Trois rôles possibles : un client crée des demandes, un prestataire
    les prend en charge et fait progresser leur statut, un admin voit
    tout (accès complet via l'admin Django). Le rôle "admin" n'est
    jamais proposé à l'inscription (voir RegisterSerializer) : il ne
    peut être attribué que côté serveur (admin Django / shell).
    """

    class Role(models.TextChoices):
        CLIENT = 'client', 'Client'
        PRESTATAIRE = 'prestataire', 'Prestataire'
        ADMIN = 'admin', 'Admin'

    role = models.CharField(max_length=20, choices=Role.choices, default=Role.CLIENT)
    telephone = models.CharField(max_length=20)

    @property
    def est_client(self):
        return self.role == self.Role.CLIENT

    @property
    def est_prestataire(self):
        return self.role == self.Role.PRESTATAIRE

    @property
    def est_admin(self):
        return self.role == self.Role.ADMIN
