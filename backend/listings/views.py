from django.db.models import Q
from rest_framework import generics, permissions
from rest_framework.permissions import AllowAny
from rest_framework.exceptions import PermissionDenied
from rest_framework.parsers import FormParser, MultiPartParser

from accounts.models import User
from .models import Category, Listing, ListingImage, SavedListing
from .permissions import IsFarmerOrReadOnly, IsListingOwnerOrReadOnly
from .serializers import (
    CategorySerializer,
    FarmerInfoSerializer,
    ListingImageUploadSerializer,
    ListingSerializer,
    SavedListingSerializer,
)


class ListingListCreateView(generics.ListCreateAPIView):
    serializer_class = ListingSerializer
    permission_classes = [IsFarmerOrReadOnly]
    pagination_class = None

    def get_queryset(self):
        qs = (
            Listing.objects.filter(status="ACTIVE")
            .select_related("farmer", "farmer__farm_profile", "category")
            .prefetch_related("images")
        )
        q = self.request.query_params.get("search")
        if q:
            qs = qs.filter(
                Q(title__icontains=q)
                | Q(description__icontains=q)
                | Q(category__name__icontains=q)
            )
        for param, field in [
            ("county", "county__iexact"),
            ("category", "category__slug"),
            ("grade", "quality_grade"),
        ]:
            val = self.request.query_params.get(param)
            if val:
                qs = qs.filter(**{field: val})
        min_price = self.request.query_params.get("min_price")
        max_price = self.request.query_params.get("max_price")
        if min_price:
            qs = qs.filter(price_per_unit__gte=min_price)
        if max_price:
            qs = qs.filter(price_per_unit__lte=max_price)
        if self.request.query_params.get("organic") == "true":
            qs = qs.filter(is_organic=True)
        ordering = self.request.query_params.get("ordering", "-created_at")
        if ordering in {"-created_at", "created_at", "price_per_unit", "-price_per_unit"}:
            qs = qs.order_by(ordering)
        return qs

    def perform_create(self, serializer):
        if self.request.user.role != "FARMER":
            raise PermissionDenied("Only farmers can post listings.")
        serializer.save(farmer=self.request.user)


class MyListingsView(generics.ListAPIView):
    serializer_class = ListingSerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return (
            Listing.objects.filter(farmer=self.request.user)
            .select_related("category", "farmer", "farmer__farm_profile")
            .prefetch_related("images")
        )


class ListingDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = ListingSerializer
    permission_classes = [IsListingOwnerOrReadOnly]
    queryset = Listing.objects.all().select_related(
        "farmer", "farmer__farm_profile", "category"
    ).prefetch_related("images")


class ListingImageUploadView(generics.CreateAPIView):
    serializer_class = ListingImageUploadSerializer
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def perform_create(self, serializer):
        listing_id = self.kwargs["pk"]
        listing = Listing.objects.get(pk=listing_id)
        if listing.farmer != self.request.user:
            raise PermissionDenied("Not your listing.")
        count = listing.images.count()
        serializer.save(listing=listing, is_cover=(count == 0), order=count)


class CategoryListView(generics.ListAPIView):
    permission_classes = [AllowAny]
    serializer_class = CategorySerializer
    queryset = Category.objects.all()
    pagination_class = None


class FarmerListView(generics.ListAPIView):
    permission_classes = [AllowAny]
    serializer_class = FarmerInfoSerializer
    pagination_class = None

    def get_queryset(self):
        return User.objects.filter(role="FARMER").select_related("farm_profile")


class FarmerDetailView(generics.RetrieveAPIView):
    permission_classes = [AllowAny]
    serializer_class = FarmerInfoSerializer
    queryset = User.objects.filter(role="FARMER").select_related("farm_profile")


class SavedListingListView(generics.ListCreateAPIView):
    serializer_class = SavedListingSerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return SavedListing.objects.filter(buyer=self.request.user).select_related(
            "listing", "listing__farmer", "listing__farmer__farm_profile", "listing__category"
        ).prefetch_related("listing__images")

    def perform_create(self, serializer):
        listing_id = self.request.data.get("listing")
        SavedListing.objects.get_or_create(buyer=self.request.user, listing_id=listing_id)


class SavedListingDetailView(generics.DestroyAPIView):
    serializer_class = SavedListingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return SavedListing.objects.filter(buyer=self.request.user)
