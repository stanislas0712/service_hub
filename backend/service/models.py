from django.db import models


class Service(models.Model):
    """Un service proposé sur la plateforme (ex : plomberie, ménage...)."""

    nom = models.CharField(max_length=120)
    description = models.TextField(blank=True)
    prix_indicatif = models.DecimalField(max_digits=8, decimal_places=2)

    class Meta:
        ordering = ['nom']

    def __str__(self):
        return self.nom
