from django.contrib.auth import get_user_model
from rest_framework import status
from rest_framework.test import APITestCase

User = get_user_model()


class AuthFlowTests(APITestCase):
    """Vérifie le cycle d'authentification de bout en bout."""

    def test_register_creates_user_with_role_and_telephone(self):
        reponse = self.client.post('/api/auth/register/', {
            'username': 'alice',
            'telephone': '0600000001',
            'password': 'MotDePasse123!',
            'role': 'client',
        })
        self.assertEqual(reponse.status_code, status.HTTP_201_CREATED)
        utilisateur = User.objects.get(username='alice')
        self.assertEqual(utilisateur.telephone, '0600000001')
        self.assertEqual(utilisateur.role, 'client')
        # Le mot de passe ne doit jamais être renvoyé en clair.
        self.assertNotIn('password', reponse.data)

    def test_login_returns_access_and_refresh_tokens(self):
        User.objects.create_user(username='bob', telephone='0600000002', password='MotDePasse123!', role='client')
        reponse = self.client.post('/api/auth/login/', {'username': 'bob', 'password': 'MotDePasse123!'})
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        self.assertIn('access', reponse.data)
        self.assertIn('refresh', reponse.data)

    def test_me_requires_authentication(self):
        reponse = self.client.get('/api/auth/me/')
        self.assertEqual(reponse.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_register_rejects_admin_role(self):
        reponse = self.client.post('/api/auth/register/', {
            'username': 'faux_admin',
            'telephone': '0600000099',
            'password': 'MotDePasse123!',
            'role': 'admin',
        })
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertFalse(User.objects.filter(username='faux_admin').exists())

    def test_login_unknown_username_gives_specific_message(self):
        reponse = self.client.post('/api/auth/login/', {'username': 'inconnu', 'password': 'peu-importe'})
        self.assertEqual(reponse.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(reponse.data['detail'], 'Utilisateur non trouvé sur la plateforme.')

    def test_login_wrong_password_gives_specific_message(self):
        User.objects.create_user(username='carla', telephone='0600000003', password='MotDePasse123!', role='client')
        reponse = self.client.post('/api/auth/login/', {'username': 'carla', 'password': 'mauvais'})
        self.assertEqual(reponse.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(reponse.data['detail'], 'Mot de passe incorrect.')

    def test_forgot_password_resets_with_matching_username_and_telephone(self):
        User.objects.create_user(username='diane', telephone='0600000004', password='AncienMdp123!', role='client')
        reponse = self.client.post('/api/auth/mot-de-passe-oublie/', {
            'username': 'diane', 'telephone': '0600000004', 'nouveau_mot_de_passe': 'NouveauMdp123!',
        })
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        connexion = self.client.post('/api/auth/login/', {'username': 'diane', 'password': 'NouveauMdp123!'})
        self.assertEqual(connexion.status_code, status.HTTP_200_OK)

    def test_forgot_password_rejects_mismatched_telephone(self):
        User.objects.create_user(username='eric', telephone='0600000005', password='AncienMdp123!', role='client')
        reponse = self.client.post('/api/auth/mot-de-passe-oublie/', {
            'username': 'eric', 'telephone': '0000000000', 'nouveau_mot_de_passe': 'NouveauMdp123!',
        })
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)
