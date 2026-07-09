from django.contrib.auth import get_user_model
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken

from .serializers import (
    ChangePasswordSerializer,
    ForgotPasswordSerializer,
    RegisterSerializer,
    UserSerializer,
    UserUpdateSerializer,
)

User = get_user_model()


class RegisterView(generics.CreateAPIView):
    """POST /auth/register/ : création de compte (client ou prestataire)."""

    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]


class LoginView(APIView):
    """POST /auth/login/ {username, password} -> {access, refresh}.

    Vue maison plutôt que le TokenObtainPairView standard de SimpleJWT :
    renvoie un message distinct selon que le compte n'existe pas ou que
    le mot de passe est incorrect, pour un message d'erreur exploitable
    côté mobile plutôt que le "No active account found..." générique."""

    permission_classes = [permissions.AllowAny]

    def post(self, request):
        username = request.data.get('username') or ''
        password = request.data.get('password') or ''
        try:
            utilisateur = User.objects.get(username=username)
        except User.DoesNotExist:
            return Response(
                {'detail': 'Utilisateur non trouvé sur la plateforme.'},
                status=status.HTTP_401_UNAUTHORIZED,
            )
        if not utilisateur.check_password(password):
            return Response(
                {'detail': 'Mot de passe incorrect.'}, status=status.HTTP_401_UNAUTHORIZED,
            )
        if not utilisateur.is_active:
            return Response(
                {'detail': 'Ce compte est désactivé.'}, status=status.HTTP_401_UNAUTHORIZED,
            )
        refresh = RefreshToken.for_user(utilisateur)
        return Response({'access': str(refresh.access_token), 'refresh': str(refresh)})


class ForgotPasswordView(generics.GenericAPIView):
    """POST /auth/mot-de-passe-oublie/ : réinitialisation du mot de passe
    via username + téléphone (voir ForgotPasswordSerializer)."""

    serializer_class = ForgotPasswordSerializer
    permission_classes = [permissions.AllowAny]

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
