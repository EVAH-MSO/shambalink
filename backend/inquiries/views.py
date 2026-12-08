from rest_framework import generics, permissions
from rest_framework.exceptions import PermissionDenied

from .models import Inquiry
from .serializers import InquirySerializer


class InquiryCreateListView(generics.ListCreateAPIView):
    serializer_class = InquirySerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return Inquiry.objects.filter(buyer=self.request.user).select_related(
            "listing", "listing__farmer", "listing__farmer__farm_profile", "buyer"
        )

    def perform_create(self, serializer):
        if self.request.user.role != "BUYER":
            raise PermissionDenied("Only buyers can send inquiries.")
        serializer.save(buyer=self.request.user)


class ReceivedInquiriesView(generics.ListAPIView):
    serializer_class = InquirySerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return Inquiry.objects.filter(listing__farmer=self.request.user).select_related(
            "listing", "buyer"
        )
