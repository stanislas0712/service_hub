from django.contrib import admin
from django.contrib.auth.admin import UserAdmin

from .models import User


@admin.register(User)
class CustomUserAdmin(UserAdmin):
    fieldsets = UserAdmin.fieldsets + (
        ('Rôle ServiceHub', {'fields': ('role', 'telephone')}),
    )
    list_display = (
        'username', 'telephone', 'mot_de_passe_defini', 'role', 'statut', 'is_staff',
    )
    list_filter = ('role', 'is_active', 'is_staff')
    search_fields = ('username', 'telephone')

    @admin.display(description='Mot de passe', boolean=True)
    def mot_de_passe_defini(self, obj):
        # Aucune raison d'exposer même un fragment du hash dans l'UI
        # admin : ça n'augmente le confort d'aucun cas d'usage réel et
        # élargit ce qu'un compte admin compromis peut exfiltrer.
        return bool(obj.password)

    @admin.display(description='Statut', boolean=True)
    def statut(self, obj):
        return obj.is_active
