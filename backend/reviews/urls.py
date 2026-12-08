from django.urls import path
from .views import ReviewCreateView, FarmerReviewsView, ListingReviewsView
urlpatterns = [
    path("reviews/", ReviewCreateView.as_view()),
    path("reviews/farmer/<int:pk>/", FarmerReviewsView.as_view()),
    path("reviews/listing/<int:pk>/", ListingReviewsView.as_view()),
]
