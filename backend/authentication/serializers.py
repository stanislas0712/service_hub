from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from .models import CodeReinitialisation
from .tokens import revoquer_tous_les_jetons

User = get_user_model()


class UserSerializer(serializers.ModelSerializer):
    """Représentation du profil, renvoyée par GET /auth/me/."""

    class Meta:
        model = User
        fields = ['id', 'username', 'telephone', 'role']


class RegisterSerializer(serializers.ModelSerializer):
    """Création de compte : POST /auth/register/ {username, telephone, password, role}.

    Le rôle "admin" n'est jamais autorisé ici, même via un appel API
    direct : seuls "client" et "prestataire" sont proposés à
    l'inscription. Un compte admin ne peut être créé que côté serveur
    (admin Django ou `createsuperuser`).
    """

    password = serializers.CharField(write_only=True, validators=[validate_password])
    role = serializers.ChoiceField(choices=[User.Role.CLIENT, User.Role.PRESTATAIRE])

    class Meta:
        model = User
        fields = ['username', 'telephone', 'password', 'role']

    def create(self, validated_data):
        return User.objects.create_user(
            username=validated_data['username'],
            telephone=validated_data['telephone'],
            password=validated_data['password'],
            role=validated_data['role'],
        )


class UserUpdateSerializer(serializers.ModelSerializer):
    """Mise à jour du profil : PATCH /auth/me/ {username?, telephone?}."""

    class Meta:
        model = User
        fields = ['username', 'telephone']
        extra_kwargs = {
            'username': {'required': False},
            'telephone': {'required': False},
        }


class ChangePasswordSerializer(serializers.Serializer):
    """Changement de mot de passe : POST /auth/change-password/."""

    ancien_mot_de_passe = serializers.CharField(write_only=True)
    nouveau_mot_de_passe = serializers.CharField(write_only=True, validators=[validate_password])

    def validate_ancien_mot_de_passe(self, value):
        user = self.context['request'].user
        if not user.check_password(value):
            raise serializers.ValidationError("L'ancien mot de passe est incorrect.")
        return value

    def save(self):
        user = self.context['request'].user
        user.set_password(self.validated_data['nouveau_mot_de_passe'])
        user.save(update_fields=['password'])
        revoquer_tous_les_jetons(user)
        return user


class DemandeCodeReinitialisationSerializer(serializers.Serializer):
    """Étape 1/2 : POST /auth/mot-de-passe-oublie/demander-code/
    {username, telephone}.

    Ne réinitialise rien : génère un code à usage unique envoyé au
    téléphone déclaré, pour prouver que l'appelant y a bien accès avant
    d'autoriser quoi que ce soit (voir CodeReinitialisation)."""

    username = serializers.CharField()
    telephone = serializers.CharField()

    def validate(self, attrs):
        try:
            utilisateur = User.objects.get(username=attrs['username'], telephone=attrs['telephone'])
        except User.DoesNotExist:
            # Message volontairement générique : ne pas révéler si c'est le
            # nom d'utilisateur ou le téléphone qui ne correspond pas.
            raise serializers.ValidationError(
                "Aucun compte ne correspond à ce nom d'utilisateur et ce numéro de téléphone."
            )
        attrs['utilisateur'] = utilisateur
        return attrs

    def save(self):
        return CodeReinitialisation.generer(self.validated_data['utilisateur'])


class ConfirmerReinitialisationSerializer(serializers.Serializer):
    """Étape 2/2 : POST /auth/mot-de-passe-oublie/confirmer/
    {username, code, nouveau_mot_de_passe}.

    Vérifie le code obtenu à l'étape 1 (non expiré, non déjà utilisé)
    avant d'autoriser le changement de mot de passe."""

    username = serializers.CharField()
    code = serializers.CharField()
    nouveau_mot_de_passe = serializers.CharField(write_only=True, validators=[validate_password])

    def validate(self, attrs):
        try:
            utilisateur = User.objects.get(username=attrs['username'])
        except User.DoesNotExist:
            raise serializers.ValidationError('Code invalide ou expiré.')

        code = (
            utilisateur.codes_reinitialisation.filter(utilise=False).order_by('-cree_le').first()
        )
        if code is None or not code.est_valide(attrs['code']):
            raise serializers.ValidationError('Code invalide ou expiré.')

        attrs['utilisateur'] = utilisateur
        attrs['code_instance'] = code
        return attrs

    def save(self):
        utilisateur = self.validated_data['utilisateur']
        code = self.validated_data['code_instance']

        utilisateur.set_password(self.validated_data['nouveau_mot_de_passe'])
        utilisateur.save(update_fields=['password'])

        code.utilise = True
        code.save(update_fields=['utilise'])

        revoquer_tous_les_jetons(utilisateur)
        return utilisateur
