from rest_framework import generics, permissions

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
            queryset = queryset.filter(nom__icontains=recherche)
        return queryset
