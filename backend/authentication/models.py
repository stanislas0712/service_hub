import secrets

from django.contrib.auth.models import AbstractUser
from django.db import models
from django.utils import timezone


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


class CodeReinitialisation(models.Model):
    """Code de réinitialisation de mot de passe à usage unique (6 chiffres,
    valable 10 minutes), envoyé au numéro de téléphone déclaré du compte.

    Remplace l'ancien flux qui réinitialisait directement le mot de passe
    sur simple correspondance username + téléphone (vulnérable : le
    téléphone n'est pas un secret et n'était jamais vérifié). Ici,
    l'utilisateur doit prouver qu'il a bien accès à ce téléphone en
    recopiant le code reçu."""

    DUREE_VALIDITE = timezone.timedelta(minutes=10)

    utilisateur = models.ForeignKey(
        'authentication.User', on_delete=models.CASCADE, related_name='codes_reinitialisation',
    )
    code = models.CharField(max_length=6)
    cree_le = models.DateTimeField(auto_now_add=True)
    expire_le = models.DateTimeField()
    utilise = models.BooleanField(default=False)

    @classmethod
    def generer(cls, utilisateur):
        code = f'{secrets.randbelow(1_000_000):06d}'
        return cls.objects.create(
            utilisateur=utilisateur, code=code, expire_le=timezone.now() + cls.DUREE_VALIDITE,
        )

    def est_valide(self, code_saisi):
        return (
            not self.utilise
            and self.code == code_saisi
            and timezone.now() <= self.expire_le
        )
