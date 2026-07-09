from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

from .models import Service

User = get_user_model()


class ServicePermissionTests(APITestCase):
    """La création de service est ouverte aux deux rôles ; seule
    l'authentification est requise côté serveur."""

    def setUp(self):
        self.client_user = User.objects.create_user(
            username='alice', telephone='0600000001', password='MotDePasse123!', role='client',
        )
        self.prestataire = User.objects.create_user(
            username='bob', telephone='0600000002', password='MotDePasse123!', role='prestataire',
        )

    def test_prestataire_can_create_service(self):
        self.client.force_authenticate(self.prestataire)
        reponse = self.client.post('/api/services/', {
            'nom': 'Plomberie', 'description': 'Reparation', 'prix_indicatif': '60.00',
        })
        self.assertEqual(reponse.status_code, status.HTTP_201_CREATED)
        self.assertEqual(Service.objects.count(), 1)

    def test_client_can_create_service(self):
        # Un client peut créer le service qu'il recherche s'il n'existe
        # pas encore, pour pouvoir ensuite créer sa demande dessus.
        self.client.force_authenticate(self.client_user)
        reponse = self.client.post('/api/services/', {
            'nom': 'Peinture', 'description': 'Peinture interieure', 'prix_indicatif': '80.00',
        })
        self.assertEqual(reponse.status_code, status.HTTP_201_CREATED)
        self.assertEqual(Service.objects.count(), 1)

    def test_list_services_requires_authentication(self):
        reponse = self.client.get('/api/services/')
        self.assertEqual(reponse.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_prestataire_can_update_service(self):
        service = Service.objects.create(nom='Plomberie', description='Reparation', prix_indicatif='60.00')
        self.client.force_authenticate(self.prestataire)
        reponse = self.client.patch(f'/api/services/{service.id}/', {'prix_indicatif': '65.00'})
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        service.refresh_from_db()
        self.assertEqual(str(service.prix_indicatif), '65.00')

    def test_client_cannot_update_service(self):
        # Le client peut créer un service manquant, mais ne modifie pas
        # ceux déjà enregistrés : cette gestion revient au prestataire.
        service = Service.objects.create(nom='Plomberie', description='Reparation', prix_indicatif='60.00')
        self.client.force_authenticate(self.client_user)
        reponse = self.client.patch(f'/api/services/{service.id}/', {'prix_indicatif': '65.00'})
        self.assertEqual(reponse.status_code, status.HTTP_403_FORBIDDEN)

    def test_search_ignores_accents(self):
        # Un client qui tape "demenagement" (sans accent) doit retrouver
        # le service "Déménagement" (avec accent) enregistré en base.
        Service.objects.create(nom='Déménagement', description='Aide au demenagement', prix_indicatif='120.00')
        Service.objects.create(nom='Jardinage', description='Entretien du jardin', prix_indicatif='35.00')
        self.client.force_authenticate(self.client_user)
        reponse = self.client.get('/api/services/', {'q': 'demenagement'})
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        noms = [s['nom'] for s in reponse.data['results']]
        self.assertEqual(noms, ['Déménagement'])
