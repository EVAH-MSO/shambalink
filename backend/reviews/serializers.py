from rest_framework import serializers
from .models import Review
class ReviewSerializer(serializers.ModelSerializer):
    buyer_username = serializers.CharField(source="buyer.username", read_only=True)
    listing_title = serializers.CharField(source="listing.title", read_only=True)
    class Meta:
        model = Review
        fields = ["id","order","listing","listing_title","farmer","buyer","buyer_username","rating","comment","created_at"]
        read_only_fields = ["farmer","buyer","listing","created_at"]
