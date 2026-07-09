from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView

from .views import (
    ChangePasswordView,
    ConfirmerReinitialisationView,
    DemanderCodeReinitialisationView,
    LoginView,
    LogoutView,
    MeView,
    RegisterView,
)

urlpatterns = [
    path('auth/register/', RegisterView.as_view(), name='auth-register'),
    path('auth/login/', LoginView.as_view(), name='auth-login'),
    path('auth/logout/', LogoutView.as_view(), name='auth-logout'),
    path('auth/refresh/', TokenRefreshView.as_view(), name='auth-refresh'),
    path('auth/me/', MeView.as_view(), name='auth-me'),
    path('auth/change-password/', ChangePasswordView.as_view(), name='auth-change-password'),
    path(
        'auth/mot-de-passe-oublie/demander-code/',
        DemanderCodeReinitialisationView.as_view(),
        name='auth-forgot-password-request',
    ),
    path(
        'auth/mot-de-passe-oublie/confirmer/',
        ConfirmerReinitialisationView.as_view(),
        name='auth-forgot-password-confirm',
    ),
]
