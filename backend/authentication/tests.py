from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import override_settings
from rest_framework import status
from rest_framework.test import APITestCase

from .models import CodeReinitialisation

User = get_user_model()


class AuthFlowTests(APITestCase):
    """Vérifie le cycle d'authentification de bout en bout."""

    def setUp(self):
        # Le throttling (voir settings.REST_FRAMEWORK) utilise le cache
        # Django, qui n'est pas réinitialisé entre les tests comme la
        # base de données : sans ce clear, les compteurs s'accumuleraient
        # d'un test à l'autre et déclencheraient de faux 429.
        cache.clear()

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

    def test_logout_blacklists_refresh_token(self):
        User.objects.create_user(username='ines', telephone='0600000009', password='MotDePasse123!', role='client')
        connexion = self.client.post('/api/auth/login/', {'username': 'ines', 'password': 'MotDePasse123!'})
        access = connexion.data['access']
        refresh = connexion.data['refresh']

        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {access}')
        deconnexion = self.client.post('/api/auth/logout/', {'refresh': refresh})
        self.assertEqual(deconnexion.status_code, status.HTTP_204_NO_CONTENT)

        rafraichissement = self.client.post('/api/auth/refresh/', {'refresh': refresh})
        self.assertEqual(rafraichissement.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_password_reset_flow_with_valid_code(self):
        # Étape 1 : demande de code (pas de réinitialisation immédiate,
        # contrairement à l'ancien flux vulnérable).
        User.objects.create_user(username='diane', telephone='0600000004', password='AncienMdp123!', role='client')
        demande = self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'diane', 'telephone': '0600000004',
        })
        self.assertEqual(demande.status_code, status.HTTP_200_OK)

        # Étape 2 : confirmation avec le code réellement généré.
        code = CodeReinitialisation.objects.get(utilisateur__username='diane')
        confirmation = self.client.post('/api/auth/mot-de-passe-oublie/confirmer/', {
            'username': 'diane', 'code': code.code, 'nouveau_mot_de_passe': 'NouveauMdp123!',
        })
        self.assertEqual(confirmation.status_code, status.HTTP_200_OK)

        connexion = self.client.post('/api/auth/login/', {'username': 'diane', 'password': 'NouveauMdp123!'})
        self.assertEqual(connexion.status_code, status.HTTP_200_OK)

    @override_settings(DEBUG=True)
    def test_password_reset_request_includes_demo_code_when_debug(self):
        # Pas de vraie passerelle SMS dans ce périmètre : en mode
        # développement/démo, le code est aussi renvoyé dans la réponse
        # pour pouvoir tester le flux sans accès à la console serveur.
        User.objects.create_user(username='irene', telephone='0600000011', password='AncienMdp123!', role='client')
        reponse = self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'irene', 'telephone': '0600000011',
        })
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        code = CodeReinitialisation.objects.get(utilisateur__username='irene')
        self.assertEqual(reponse.data['code_demo'], code.code)

    @override_settings(DEBUG=False, ALLOWED_HOSTS=['testserver'])
    def test_password_reset_request_hides_demo_code_when_not_debug(self):
        User.objects.create_user(username='jacques', telephone='0600000012', password='AncienMdp123!', role='client')
        reponse = self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'jacques', 'telephone': '0600000012',
        })
        self.assertEqual(reponse.status_code, status.HTTP_200_OK)
        self.assertNotIn('code_demo', reponse.data)

    def test_password_reset_request_rejects_mismatched_telephone(self):
        User.objects.create_user(username='eric', telephone='0600000005', password='AncienMdp123!', role='client')
        reponse = self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'eric', 'telephone': '0000000000',
        })
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)

    def test_password_reset_confirm_rejects_wrong_code(self):
        User.objects.create_user(username='fabrice', telephone='0600000006', password='AncienMdp123!', role='client')
        self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'fabrice', 'telephone': '0600000006',
        })
        reponse = self.client.post('/api/auth/mot-de-passe-oublie/confirmer/', {
            'username': 'fabrice', 'code': '000000', 'nouveau_mot_de_passe': 'NouveauMdp123!',
        })
        self.assertEqual(reponse.status_code, status.HTTP_400_BAD_REQUEST)

    def test_password_reset_code_cannot_be_reused(self):
        User.objects.create_user(username='gerald', telephone='0600000007', password='AncienMdp123!', role='client')
        self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'gerald', 'telephone': '0600000007',
        })
        code = CodeReinitialisation.objects.get(utilisateur__username='gerald')
        premiere = self.client.post('/api/auth/mot-de-passe-oublie/confirmer/', {
            'username': 'gerald', 'code': code.code, 'nouveau_mot_de_passe': 'NouveauMdp123!',
        })
        self.assertEqual(premiere.status_code, status.HTTP_200_OK)

        seconde = self.client.post('/api/auth/mot-de-passe-oublie/confirmer/', {
            'username': 'gerald', 'code': code.code, 'nouveau_mot_de_passe': 'AutreMdp123!',
        })
        self.assertEqual(seconde.status_code, status.HTTP_400_BAD_REQUEST)

    def test_password_reset_revokes_previous_tokens(self):
        User.objects.create_user(username='helene', telephone='0600000008', password='AncienMdp123!', role='client')
        connexion = self.client.post('/api/auth/login/', {'username': 'helene', 'password': 'AncienMdp123!'})
        ancien_refresh = connexion.data['refresh']

        self.client.post('/api/auth/mot-de-passe-oublie/demander-code/', {
            'username': 'helene', 'telephone': '0600000008',
        })
        code = CodeReinitialisation.objects.get(utilisateur__username='helene')
        self.client.post('/api/auth/mot-de-passe-oublie/confirmer/', {
            'username': 'helene', 'code': code.code, 'nouveau_mot_de_passe': 'NouveauMdp123!',
        })

        rafraichissement = self.client.post('/api/auth/refresh/', {'refresh': ancien_refresh})
        self.assertEqual(rafraichissement.status_code, status.HTTP_401_UNAUTHORIZED)


class ThrottlingTests(APITestCase):
    """Vérifie que le throttling limite bien les tentatives de connexion."""

    def setUp(self):
        cache.clear()

    def tearDown(self):
        cache.clear()

    def test_login_is_throttled_after_repeated_attempts(self):
        User.objects.create_user(username='julie', telephone='0600000010', password='MotDePasse123!', role='client')
        # Le scope 'login' est fixé à 5/minute (voir settings.REST_FRAMEWORK).
        for _ in range(5):
            self.client.post('/api/auth/login/', {'username': 'julie', 'password': 'mauvais'})
        bloquee = self.client.post('/api/auth/login/', {'username': 'julie', 'password': 'mauvais'})
        self.assertEqual(bloquee.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
