from rest_framework import generics, permissions
from rest_framework.exceptions import PermissionDenied, ValidationError
from .models import Review
from .serializers import ReviewSerializer

class ReviewCreateView(generics.CreateAPIView):
    serializer_class = ReviewSerializer
    permission_classes = [permissions.IsAuthenticated]
    def perform_create(self, serializer):
        if self.request.user.role != "BUYER": raise PermissionDenied()
        from orders.models import Order
        try: order = Order.objects.get(id=self.request.data.get("order"), buyer=self.request.user)
        except Order.DoesNotExist: raise ValidationError("Order not found.")
        if order.status != "DELIVERED": raise ValidationError("Deliver first.")
        if order.buyer_rated: raise ValidationError("Already reviewed.")
        serializer.save(buyer=self.request.user, farmer=order.farmer, listing=order.listing)
        order.buyer_rated = True; order.save()

class FarmerReviewsView(generics.ListAPIView):
    serializer_class = ReviewSerializer
    pagination_class = None
    def get_queryset(self): return Review.objects.filter(farmer_id=self.kwargs["pk"]).select_related("buyer","listing")

class ListingReviewsView(generics.ListAPIView):
    serializer_class = ReviewSerializer
    pagination_class = None
    def get_queryset(self): return Review.objects.filter(listing_id=self.kwargs["pk"]).select_related("buyer")
