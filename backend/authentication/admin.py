from django.contrib import admin
from django.contrib.auth.admin import UserAdmin

from .models import User


@admin.register(User)
class CustomUserAdmin(UserAdmin):
    fieldsets = UserAdmin.fieldsets + (
        ('Rôle ServiceHub', {'fields': ('role', 'telephone')}),
    )
    list_display = (
        'username', 'telephone', 'mot_de_passe_hache', 'role', 'statut', 'is_staff',
    )
    list_filter = ('role', 'is_active', 'is_staff')
    search_fields = ('username', 'telephone')

    @admin.display(description='Mot de passe (haché)')
    def mot_de_passe_hache(self, obj):
        return f'{obj.password[:40]}…' if obj.password else '—'

    @admin.display(description='Statut', boolean=True)
    def statut(self, obj):
        return obj.is_active
