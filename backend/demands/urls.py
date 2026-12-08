from django.urls import path

from .views import DemandRequestListCreateView

urlpatterns = [
    path("", DemandRequestListCreateView.as_view(), name="demand-list-create"),
]