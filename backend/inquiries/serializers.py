from rest_framework import serializers

from listings.serializers import ListingSerializer
from .models import Inquiry


class InquirySerializer(serializers.ModelSerializer):
    listing_detail = ListingSerializer(source="listing", read_only=True)
    buyer_username = serializers.CharField(source="buyer.username", read_only=True)

    class Meta:
        model = Inquiry
        fields = [
            "id", "listing", "listing_detail", "buyer", "buyer_username",
            "message", "quantity_needed", "phone", "status", "created_at",
        ]
        read_only_fields = ["buyer", "created_at", "status"]
