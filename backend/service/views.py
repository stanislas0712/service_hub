from rest_framework import generics, permissions, status
from rest_framework.response import Response

from .models import Service
from .serializers import ServiceSerializer


class ServiceListView(generics.ListCreateAPIView):
    """GET /services/ : catalogue des services, paginé, accessible aux deux
    rôles. POST /services/ : ajout d'un service, réservé aux prestataires
    (ce sont eux qui proposent les services sur la plateforme)."""

    queryset = Service.objects.all()
    serializer_class = ServiceSerializer
    permission_classes = [permissions.IsAuthenticated]

    def create(self, request, *args, **kwargs):
        if not request.user.est_prestataire:
            return Response(
                {'detail': 'Seuls les prestataires peuvent ajouter un service.'},
                status=status.HTTP_403_FORBIDDEN,
            )
        return super().create(request, *args, **kwargs)
