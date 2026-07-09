from rest_framework import generics, permissions, status
from rest_framework.response import Response

from common.texte import normaliser

from .models import Service
from .serializers import ServiceSerializer


class ServiceListView(generics.ListCreateAPIView):
    """GET /services/ : catalogue des services, paginé, accessible aux deux
    rôles. POST /services/ : ajout d'un service, ouvert au client comme au
    prestataire (un client peut créer le service qu'il recherche s'il
    n'existe pas encore dans le catalogue)."""

    serializer_class = ServiceSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = Service.objects.all()
        recherche = self.request.query_params.get('q')
        if recherche:
            # Recherche insensible aux accents (ex : "demenagement" doit
            # retrouver "Déménagement") : pas possible avec un simple
            # icontains SQL, donc filtrée en Python après normalisation.
            # Le catalogue reste de taille modeste, ce coût est négligeable.
            cible = normaliser(recherche)
            queryset = [s for s in queryset if cible in normaliser(s.nom)]
        return queryset


class ServiceDetailView(generics.RetrieveUpdateAPIView):
    """GET /services/<id>/ : détail d'un service. PATCH/PUT : modification,
    réservée aux prestataires (et à l'admin) qui gèrent le catalogue —
    un client peut créer un service manquant mais ne modifie pas ceux
    déjà enregistrés."""

    queryset = Service.objects.all()
    serializer_class = ServiceSerializer
    permission_classes = [permissions.IsAuthenticated]

    def update(self, request, *args, **kwargs):
        if not (request.user.est_prestataire or request.user.est_admin):
            return Response(
                {'detail': 'Seuls les prestataires peuvent modifier un service.'},
                status=status.HTTP_403_FORBIDDEN,
            )
        return super().update(request, *args, **kwargs)
