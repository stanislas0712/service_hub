import logging

from django.conf import settings
from django.contrib.auth import get_user_model
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.tokens import RefreshToken

from .serializers import (
    ChangePasswordSerializer,
    ConfirmerReinitialisationSerializer,
    DemandeCodeReinitialisationSerializer,
    RegisterSerializer,
    UserSerializer,
    UserUpdateSerializer,
)
from .sms import envoyer_sms
from .throttling import LoginRateThrottle, MotDePasseOublieRateThrottle

User = get_user_model()
logger = logging.getLogger('authentication.security')


class RegisterView(generics.CreateAPIView):
    """POST /auth/register/ : création de compte (client ou prestataire)."""

    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]


class LoginView(APIView):
    """POST /auth/login/ {username, password} -> {access, refresh}.

    Vue maison plutôt que le TokenObtainPairView standard de SimpleJWT :
    renvoie un message distinct selon que le compte n'existe pas ou que
    le mot de passe est incorrect, pour un message d'erreur exploitable
    côté mobile plutôt que le "No active account found..." générique.
    Compensé par un throttling strict (LoginRateThrottle) : ce choix UX
    facilite l'énumération de comptes, la limite de débit rend son
    exploitation automatisée impraticable."""

    permission_classes = [permissions.AllowAny]
    throttle_classes = [LoginRateThrottle]

    def post(self, request):
        username = request.data.get('username') or ''
        password = request.data.get('password') or ''
        try:
            utilisateur = User.objects.get(username=username)
        except User.DoesNotExist:
            logger.warning('Connexion échouée : utilisateur inconnu (%s)', username)
            return Response(
                {'detail': 'Utilisateur non trouvé sur la plateforme.'},
                status=status.HTTP_401_UNAUTHORIZED,
            )
        if not utilisateur.check_password(password):
            logger.warning('Connexion échouée : mot de passe incorrect (%s)', username)
            return Response(
                {'detail': 'Mot de passe incorrect.'}, status=status.HTTP_401_UNAUTHORIZED,
            )
        if not utilisateur.is_active:
            return Response(
                {'detail': 'Ce compte est désactivé.'}, status=status.HTTP_401_UNAUTHORIZED,
            )
        refresh = RefreshToken.for_user(utilisateur)
        return Response({'access': str(refresh.access_token), 'refresh': str(refresh)})


class LogoutView(APIView):
    """POST /auth/logout/ {refresh} : blackliste le refresh token pour
    qu'il ne puisse plus être rejoué même s'il est intercepté après la
    déconnexion (voir rest_framework_simplejwt.token_blacklist)."""

    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        try:
            RefreshToken(request.data.get('refresh', '')).blacklist()
        except TokenError:
            pass
        return Response(status=status.HTTP_204_NO_CONTENT)


class DemanderCodeReinitialisationView(generics.GenericAPIView):
    """Étape 1/2 : POST /auth/mot-de-passe-oublie/demander-code/
    {username, telephone} -> envoie un code par SMS (simulé, voir sms.py).

    Ne réinitialise rien elle-même : c'est ConfirmerReinitialisationView
    qui vérifie le code avant d'autoriser le changement de mot de passe."""

    serializer_class = DemandeCodeReinitialisationSerializer
    permission_classes = [permissions.AllowAny]
    throttle_classes = [MotDePasseOublieRateThrottle]

    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        code = serializer.save()
        envoyer_sms(code.utilisateur.telephone, f'Votre code ServiceHub : {code.code}')

        reponse = {'detail': 'Un code de vérification a été envoyé par SMS.'}
        if settings.DEBUG:
            # Pas de vraie passerelle SMS dans le périmètre de ce test :
            # en développement/démo (DEBUG=True uniquement, jamais en
            # production), le code est aussi renvoyé ici pour pouvoir
            # tester le flux sans accès à la console du serveur.
            reponse['code_demo'] = code.code
        return Response(reponse)


class ConfirmerReinitialisationView(generics.GenericAPIView):
    """Étape 2/2 : POST /auth/mot-de-passe-oublie/confirmer/
    {username, code, nouveau_mot_de_passe}."""

    serializer_class = ConfirmerReinitialisationSerializer
    permission_classes = [permissions.AllowAny]
    throttle_classes = [MotDePasseOublieRateThrottle]

    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response({'detail': 'Mot de passe réinitialisé avec succès.'})


class MeView(APIView):
    """GET /auth/me/ : profil. PATCH : modification (username/telephone).
    DELETE : suppression définitive du compte."""

    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        return Response(UserSerializer(request.user).data)

    def patch(self, request):
        serializer = UserUpdateSerializer(request.user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(UserSerializer(request.user).data)

    def delete(self, request):
        request.user.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class ChangePasswordView(APIView):
    """POST /auth/change-password/ {ancien_mot_de_passe, nouveau_mot_de_passe}."""

    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        serializer = ChangePasswordSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response({'detail': 'Mot de passe mis à jour.'})
