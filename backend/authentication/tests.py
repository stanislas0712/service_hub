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
