from django.db.models import Q
from django.shortcuts import get_object_or_404
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView

from common.texte import normaliser
from paiement.models import Paiement

from .models import Demande
from .serializers import DemandeCreateSerializer, DemandeSerializer


class DemandeListCreateView(generics.ListCreateAPIView):
    """GET /demandes/ (liste filtrée selon le rôle) + POST /demandes/ (client)."""

    permission_classes = [permissions.IsAuthenticated]

    def get_serializer_class(self):
        return DemandeCreateSerializer if self.request.method == 'POST' else DemandeSerializer

    def get_queryset(self):
        user = self.request.user
        if user.est_admin:
            # L'admin voit toutes les demandes, tous clients/prestataires
            # confondus.
            queryset = Demande.objects.all()
        elif user.est_prestataire:
            # Un prestataire voit les demandes qu'il a déjà prises en
            # charge, plus les nouvelles demandes pas encore assignées
            # (qu'il peut "récupérer" en faisant progresser leur statut).
            queryset = Demande.objects.filter(
                Q(prestataire=user) | Q(statut=Demande.Statut.NOUVELLE, prestataire__isnull=True)
            )
        else:
            queryset = Demande.objects.filter(client=user)

        queryset = queryset.select_related('service', 'client', 'prestataire')

        statut = self.request.query_params.get('statut')
        if statut:
            queryset = queryset.filter(statut=statut)

        recherche = self.request.query_params.get('q')
        if recherche:
            # Recherche insensible aux accents (voir service/views.py) :
            # filtrée en Python plutôt qu'en SQL, sur un queryset déjà
            # borné par le rôle/statut donc de taille raisonnable.
            cible = normaliser(recherche)
            queryset = [
                d for d in queryset
                if cible in normaliser(d.service.nom)
                or cible in normaliser(d.description)
                or cible in normaliser(d.adresse)
            ]
        return queryset

    def create(self, request, *args, **kwargs):
        if not request.user.est_client:
            return Response(
                {'detail': 'Seuls les clients peuvent créer une demande.'},
                status=status.HTTP_403_FORBIDDEN,
            )
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        demande = serializer.save()
        return Response(DemandeSerializer(demande).data, status=status.HTTP_201_CREATED)


class DemandeDetailView(generics.RetrieveAPIView):
    """GET /demandes/{id}/."""

    queryset = Demande.objects.all()
    serializer_class = DemandeSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        demande = super().get_object()
        user = self.request.user
        autorise = (
            user.est_admin
            or demande.client_id == user.id
            or demande.prestataire_id == user.id
            or (
                user.est_prestataire
                and demande.prestataire_id is None
                and demande.statut == Demande.Statut.NOUVELLE
            )
        )
        if not autorise:
            self.permission_denied(self.request, message="Vous n'avez pas accès à cette demande.")
        return demande


class DemandeStatutView(APIView):
    """PATCH /demandes/{id}/statut/ {statut}.

    - Client : peut seulement annuler ("annulee") sa propre demande tant
      qu'elle est encore "nouvelle".
    - Prestataire : fait progresser nouvelle -> en_cours -> terminee. Le
      passage à "en_cours" assigne automatiquement le prestataire courant
      s'il n'y en avait pas encore.
    """

    permission_classes = [permissions.IsAuthenticated]

    def patch(self, request, pk):
        demande = get_object_or_404(Demande, pk=pk)
        nouveau_statut = request.data.get('statut')
        user = request.user

        if nouveau_statut not in Demande.Statut.values:
            return Response({'detail': 'Statut invalide.'}, status=status.HTTP_400_BAD_REQUEST)

        if user.est_client:
            return self._changer_statut_client(demande, user, nouveau_statut)
        if user.est_prestataire:
            return self._changer_statut_prestataire(demande, user, nouveau_statut)
        return Response({'detail': 'Rôle non autorisé.'}, status=status.HTTP_403_FORBIDDEN)

    def _changer_statut_client(self, demande, user, nouveau_statut):
        if demande.client_id != user.id:
            return Response(
                {'detail': "Cette demande ne vous appartient pas."},
                status=status.HTTP_403_FORBIDDEN,
            )
        if nouveau_statut != Demande.Statut.ANNULEE or demande.statut != Demande.Statut.NOUVELLE:
            return Response(
                {'detail': "Un client ne peut qu'annuler une demande encore au statut 'nouvelle'."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        demande.statut = Demande.Statut.ANNULEE
        demande.save(update_fields=['statut'])
        return Response(DemandeSerializer(demande).data)

    def _changer_statut_prestataire(self, demande, user, nouveau_statut):
        if demande.prestataire_id not in (None, user.id):
            return Response(
                {'detail': 'Cette demande est déjà prise en charge par un autre prestataire.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        transitions_valides = {
            Demande.Statut.NOUVELLE: Demande.Statut.EN_COURS,
            Demande.Statut.EN_COURS: Demande.Statut.TERMINEE,
        }
        if transitions_valides.get(demande.statut) != nouveau_statut:
            return Response(
                {'detail': f"Transition impossible de '{demande.statut}' vers '{nouveau_statut}'."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        demande.statut = nouveau_statut
        champs_modifies = ['statut']
        if demande.prestataire_id is None:
            demande.prestataire = user
            champs_modifies.append('prestataire')
        demande.save(update_fields=champs_modifies)
        return Response(DemandeSerializer(demande).data)


class DemandePaiementView(APIView):
    """POST /demandes/{id}/paiement/ : simulation de paiement par le client."""

    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        demande = get_object_or_404(Demande, pk=pk)
        user = request.user

        if demande.client_id != user.id:
            return Response(
                {'detail': "Cette demande ne vous appartient pas."},
                status=status.HTTP_403_FORBIDDEN,
            )
        if demande.statut != Demande.Statut.TERMINEE:
            return Response(
                {'detail': "Le paiement n'est possible que pour une demande terminée."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if Paiement.objects.filter(demande=demande).exists():
            return Response(
                {'detail': 'Cette demande a déjà été payée.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        paiement = Paiement.objects.create(
            demande=demande, montant=demande.service.prix_indicatif,
        )
        return Response(
            {'detail': 'Paiement simulé effectué avec succès.', 'montant': str(paiement.montant)},
            status=status.HTTP_200_OK,
        )
