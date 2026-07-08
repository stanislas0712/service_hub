from django.urls import path

from .views import (
    DemandeDetailView,
    DemandeListCreateView,
    DemandePaiementView,
    DemandeStatutView,
)

urlpatterns = [
    path('demandes/', DemandeListCreateView.as_view(), name='demande-list-create'),
    path('demandes/<int:pk>/', DemandeDetailView.as_view(), name='demande-detail'),
    path('demandes/<int:pk>/statut/', DemandeStatutView.as_view(), name='demande-statut'),
    path('demandes/<int:pk>/paiement/', DemandePaiementView.as_view(), name='demande-paiement'),
]
