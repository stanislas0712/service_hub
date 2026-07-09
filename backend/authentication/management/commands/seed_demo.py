from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand

from service.models import Service

User = get_user_model()

SERVICES_DEMO = [
    {'nom': 'Ménage à domicile', 'description': 'Nettoyage complet du logement.', 'prix_indicatif': '45.00'},
    {'nom': 'Plomberie', 'description': 'Réparation de fuite, débouchage, installation.', 'prix_indicatif': '60.00'},
    {'nom': 'Jardinage', 'description': 'Tonte, taille de haies, entretien du jardin.', 'prix_indicatif': '35.00'},
    {'nom': 'Déménagement', 'description': 'Aide au chargement et transport de meubles.', 'prix_indicatif': '120.00'},
]


class Command(BaseCommand):
    """Crée un jeu de données de démonstration : un compte client, un
    compte prestataire et un catalogue de services de base.

    Exigence du test : "jeu de données initial (seed) avec au moins un
    compte utilisateur et un compte prestataire de démonstration".

    Usage : python manage.py seed_demo
    """

    help = 'Crée les comptes de démonstration (client_demo, prestataire_demo) et des services.'

    def handle(self, *args, **options):
        client, cree = User.objects.get_or_create(
            username='client_demo',
            defaults={'telephone': '0700000001', 'role': User.Role.CLIENT},
        )
        if cree:
            client.set_password('Demo1234!')
            client.save()
            self.stdout.write(self.style.SUCCESS('Compte client_demo créé.'))
        else:
            self.stdout.write('Compte client_demo déjà existant.')

        prestataire, cree = User.objects.get_or_create(
            username='prestataire_demo',
            defaults={'telephone': '0700000002', 'role': User.Role.PRESTATAIRE},
        )
        if cree:
            prestataire.set_password('Demo1234!')
            prestataire.save()
            self.stdout.write(self.style.SUCCESS('Compte prestataire_demo créé.'))
        else:
            self.stdout.write('Compte prestataire_demo déjà existant.')

        for donnees in SERVICES_DEMO:
            service, cree = Service.objects.get_or_create(nom=donnees['nom'], defaults=donnees)
            if cree:
                self.stdout.write(self.style.SUCCESS(f"Service « {service.nom} » créé."))

        self.stdout.write(self.style.SUCCESS('Données de démonstration prêtes.'))
