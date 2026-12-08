from django.urls import path
from .views import stk_push, status, callback
urlpatterns = [
    path("mpesa/stk-push/", stk_push),
    path("mpesa/status/<str:checkout_id>/", status),
    path("mpesa/callback/", callback),
]
