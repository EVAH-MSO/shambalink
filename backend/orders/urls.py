from django.urls import path
from .views import OrderListCreateView, ReceivedOrdersView, OrderStatusUpdateView
urlpatterns = [
    path("orders/", OrderListCreateView.as_view()),
    path("orders/received/", ReceivedOrdersView.as_view()),
    path("orders/<int:pk>/status/", OrderStatusUpdateView.as_view()),
]
