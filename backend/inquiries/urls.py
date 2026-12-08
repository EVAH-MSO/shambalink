from django.urls import path

from .views import InquiryCreateListView, ReceivedInquiriesView

urlpatterns = [
    path("inquiries/", InquiryCreateListView.as_view(), name="inquiry-list"),
    path("inquiries/received/", ReceivedInquiriesView.as_view(), name="inquiry-received"),
]
