from rest_framework import serializers

from paiement.models import Paiement

from .models import Demande


class DemandeSerializer(serializers.ModelSerializer):
    """Représentation en lecture d'une demande (listes + détail)."""

    service_nom = serializers.CharField(source='service.nom', read_only=True)
    service_prix = serializers.DecimalField(
        source='service.prix_indicatif', read_only=True, max_digits=8, decimal_places=2,
    )
    client_username = serializers.CharField(source='client.username', read_only=True)
    # `default=None` : renvoyé quand la demande n'a pas encore de
    # prestataire assigné (source='prestataire.username' échoue alors avec
    # AttributeError, DRF retombe sur cette valeur par défaut).
    prestataire_username = serializers.CharField(
        source='prestataire.username', read_only=True, default=None,
    )
    paye = serializers.SerializerMethodField()

    def get_paye(self, obj):
        return Paiement.objects.filter(demande=obj).exists()

    class Meta:
        model = Demande
        fields = [
            'id', 'service', 'service_nom', 'service_prix', 'description', 'adresse',
            'statut', 'client_username', 'prestataire_username', 'date_creation', 'paye',
        ]
        read_only_fields = ['id', 'statut', 'date_creation']


class DemandeCreateSerializer(serializers.ModelSerializer):
    """Création d'une demande par un client : {service, description, adresse}."""

    class Meta:
        model = Demande
        fields = ['service', 'description', 'adresse']

    def create(self, validated_data):
        client = self.context['request'].user
        return Demande.objects.create(client=client, **validated_data)
