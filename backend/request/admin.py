from django.contrib import admin

from .models import Demande


@admin.register(Demande)
class DemandeAdmin(admin.ModelAdmin):
    list_display = ('id', 'client', 'service', 'prestataire', 'statut', 'date_creation')
    list_filter = ('statut',)
