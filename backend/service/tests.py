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
