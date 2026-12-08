from rest_framework import generics, permissions
from rest_framework.request import Request
from rest_framework.serializers import BaseSerializer

from .models import DemandRequest
from .serializers import DemandRequestSerializer


class DemandRequestListCreateView(generics.ListCreateAPIView):
    serializer_class = DemandRequestSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        queryset = DemandRequest.objects.select_related("buyer").all()
        status_param = self.request.query_params.get("status")
        if status_param:
            queryset = queryset.filter(status=status_param.upper())
        return queryset

    def perform_create(self, serializer: BaseSerializer) -> None:
        request: Request = self.request
        serializer.save(buyer=request.user)