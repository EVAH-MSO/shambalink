from django.urls import path

from .views import (
    SavedListingDetailView,
    SavedListingListView,
    CategoryListView,
    FarmerDetailView,
    FarmerListView,
    ListingDetailView,
    ListingImageUploadView,
    ListingListCreateView,
    MyListingsView,
)

urlpatterns = [
    path("listings/", ListingListCreateView.as_view(), name="listing-list"),
    path("listings/mine/", MyListingsView.as_view(), name="listing-mine"),
    path("listings/<int:pk>/", ListingDetailView.as_view(), name="listing-detail"),
    path("listings/<int:pk>/images/", ListingImageUploadView.as_view(), name="listing-image-upload"),
    path("categories/", CategoryListView.as_view(), name="category-list"),
    path("farmers/", FarmerListView.as_view(), name="farmer-list"),
    path("farmers/<int:pk>/", FarmerDetailView.as_view(), name="farmer-detail"),
    path("saved/", SavedListingListView.as_view(), name="saved-list"),
    path("saved/<int:pk>/", SavedListingDetailView.as_view(), name="saved-detail"),
]
