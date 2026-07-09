from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

from service.models import Service

from .models import Demande

User = get_user_model()


class DemandeWorkflowTests(APITestCase):
    """Couvre la logique métier critique : création, filtrage par rôle,
    transitions de statut et attribution automatique du prestataire."""

    def setUp(self):
        self.client_user = User.objects.create_user(
            username='alice', telephone='0600000001', password='MotDePasse123!', role='client',
        )
        self.prestataire = User.objects.create_user(
            username='bob', telephone='0600000002', password='MotDePasse123!', role='prestataire',
        )
        self.autre_prestataire = User.objects.create_user(
            username='carl', telephone='0600000003', password='MotDePasse123!', role='prestataire',
        )
        self.service = Service.objects.create(nom='Plomberie', description='Reparation', prix_indicatif='60.00')

    def _creer_demande(self):
        self.client.force_authenticate(self.client_user)
        reponse = self.client.post('/api/demandes/', {
            'service': self.service.id, 'description': 'Fuite', 'adresse': '1 rue Test',
        })
        self.assertEqual(reponse.status_code, status.HTTP_201_CREATED)
        return reponse.data['id']

    def test_client_can_create_demande(self):
        demande_id = self._creer_demande()
        demande = Demande.objects.get(id=demande_id)
        self.assertEqual(demande.client, self.client_user)
        self.assertEqual(demande.statut, 'nouvelle')
        self.assertIsNone(demande.prestataire)

    def test_prestataire_cannot_create_demande(self):
        self.client.force_authenticate(self.prestataire)
        reponse = self.client.post('/api/demandes/', {
            'service': self.service.id, 'description': 'Fuite', 'adresse': '1 rue Test',
        })
        self.assertEqual(reponse.status_code, status.HTTP_403_FORBIDDEN)

    def test_demande_list_filtered_by_role(self):
        demande_id = self._creer_demande()

        # Le client ne voit que ses propres demandes.
        self.client.force_authenticate(self.client_user)
        reponse = self.client.get('/api/demandes/')
        self.assertEqual(reponse.data['count'], 1)

        # Un autre client ne doit rien voir.
        autre_client = User.objects.create_user(
            username='denise', telephone='0600000009', password='MotDePasse123!', role='client',
        )
        self.client.force_authenticate(autre_client)
        reponse = self.client.get('/api/demandes/')
        self.assertEqual(reponse.data['count'], 0)

        # Un prestataire voit la demande "nouvelle" non assignée.
        self.client.force_authenticate(self.prestataire)
        reponse = self.client.get('/api/demandes/')
        self.assertEqual(reponse.data['count'], 1)
        self.assertEqual(reponse.data['results'][0]['id'], demande_id)

    def test_prestataire_progression_assigns_and_advances_statut(self):
        demande_id = self._creer_demande()

        self.client.force_authenticate(self.prestataire)
        reponse = self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'en_cours'})
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)

        demande = Demande.objects.get(id=demande_id)
        self.assertEqual(demande.statut, 'en_cours')
        self.assertEqual(demande.prestataire, self.prestataire)

        # Un autre prestataire ne peut pas s'approprier une demande déjà prise.
        self.client.force_authenticate(self.autre_prestataire)
        reponse = self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'terminee'})
        self.assertEqual(reponse.status_code, status.HTTP_403_FORBIDDEN)

        # Le prestataire assigné peut terminer la demande.
        self.client.force_authenticate(self.prestataire)
        reponse = self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'terminee'})
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        demande.refresh_from_db()
        self.assertEqual(demande.statut, 'terminee')

    def test_client_can_only_cancel_while_nouvelle(self):
        demande_id = self._creer_demande()
        self.client.force_authenticate(self.prestataire)
        self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'en_cours'})

        # Le client ne peut plus annuler une fois en_cours.
        self.client.force_authenticate(self.client_user)
        reponse = self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'annulee'})
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)

    def test_paiement_requires_statut_terminee_and_ownership(self):
        demande_id = self._creer_demande()
        self.client.force_authenticate(self.client_user)

        # Trop tôt : la demande est encore "nouvelle".
        reponse = self.client.post(f'/api/demandes/{demande_id}/paiement/')
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)

        self.client.force_authenticate(self.prestataire)
        self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'en_cours'})
        self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'terminee'})

        # Un autre client ne peut pas payer une demande qui n'est pas la sienne.
        autre_client = User.objects.create_user(
            username='denise', telephone='0600000009', password='MotDePasse123!', role='client',
        )
        self.client.force_authenticate(autre_client)
        reponse = self.client.post(f'/api/demandes/{demande_id}/paiement/')
        self.assertEqual(reponse.status_code, status.HTTP_403_FORBIDDEN)

        # Le client propriétaire peut payer une fois la demande terminée.
        self.client.force_authenticate(self.client_user)
        reponse = self.client.post(f'/api/demandes/{demande_id}/paiement/')
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)

    def test_paye_field_and_double_payment_rejected(self):
        demande_id = self._creer_demande()
        self.client.force_authenticate(self.prestataire)
        self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'en_cours'})
        self.client.patch(f'/api/demandes/{demande_id}/statut/', {'statut': 'terminee'})

        self.client.force_authenticate(self.client_user)
        reponse = self.client.get(f'/api/demandes/{demande_id}/')
        self.assertFalse(reponse.data['paye'])

        self.client.post(f'/api/demandes/{demande_id}/paiement/')
        reponse = self.client.get(f'/api/demandes/{demande_id}/')
        self.assertTrue(reponse.data['paye'])

        # Un deuxième paiement sur la même demande doit être refusé.
        reponse = self.client.post(f'/api/demandes/{demande_id}/paiement/')
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)

    def test_demande_search_and_statut_filter(self):
        self._creer_demande()
        self.client.force_authenticate(self.client_user)

        reponse = self.client.get('/api/demandes/', {'statut': 'nouvelle'})
        self.assertEqual(reponse.data['count'], 1)
        reponse = self.client.get('/api/demandes/', {'statut': 'terminee'})
        self.assertEqual(reponse.data['count'], 0)

        reponse = self.client.get('/api/demandes/', {'q': 'Fuite'})
        self.assertEqual(reponse.data['count'], 1)
        reponse = self.client.get('/api/demandes/', {'q': 'introuvable'})
        self.assertEqual(reponse.data['count'], 0)

    def test_demande_search_ignores_accents(self):
        self.client.force_authenticate(self.client_user)
        self.client.post('/api/demandes/', {
            'service': self.service.id, 'description': 'Déménagement urgent', 'adresse': '1 rue Test',
        })

        reponse = self.client.get('/api/demandes/', {'q': 'demenagement'})
        self.assertEqual(reponse.data['count'], 1)

    def test_admin_voit_toutes_les_demandes(self):
        self._creer_demande()
        autre_client = User.objects.create_user(
            username='denise', telephone='0600000009', password='MotDePasse123!', role='client',
        )
        self.client.force_authenticate(autre_client)
        self.client.post('/api/demandes/', {
            'service': self.service.id, 'description': 'Autre fuite', 'adresse': '2 rue Autre',
        })

        admin = User.objects.create_user(
            username='admin_hub', telephone='0600000010', password='MotDePasse123!', role='admin',
        )
        self.client.force_authenticate(admin)
        reponse = self.client.get('/api/demandes/')
        self.assertEqual(reponse.data['count'], 2)
