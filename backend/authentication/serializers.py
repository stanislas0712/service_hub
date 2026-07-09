from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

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
        return user


class ForgotPasswordSerializer(serializers.Serializer):
    """Réinitialisation du mot de passe : POST /auth/mot-de-passe-oublie/
    {username, telephone, nouveau_mot_de_passe}.

    L'identité est vérifiée par la correspondance username + téléphone
    (pas de passerelle SMS/OTP réelle dans le périmètre du test — même
    logique de simulation que le paiement mobile money)."""

    username = serializers.CharField()
    telephone = serializers.CharField()
    nouveau_mot_de_passe = serializers.CharField(write_only=True, validators=[validate_password])

    def validate(self, attrs):
        try:
            utilisateur = User.objects.get(username=attrs['username'], telephone=attrs['telephone'])
        except User.DoesNotExist:
            raise serializers.ValidationError(
                "Aucun compte ne correspond à ce nom d'utilisateur et ce numéro de téléphone."
            )
        attrs['utilisateur'] = utilisateur
        return attrs

    def save(self):
        utilisateur = self.validated_data['utilisateur']
        utilisateur.set_password(self.validated_data['nouveau_mot_de_passe'])
        utilisateur.save(update_fields=['password'])
        return utilisateur
