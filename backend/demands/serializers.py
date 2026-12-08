from rest_framework import serializers

from .models import DemandRequest


class DemandRequestSerializer(serializers.ModelSerializer):
    buyer_username = serializers.CharField(source="buyer.username", read_only=True)
    buyer_county = serializers.CharField(source="buyer.county", read_only=True)

    class Meta:
        model = DemandRequest
        fields = [
            "id",
            "buyer",
            "buyer_username",
            "buyer_county",
            "produce_name",
            "quantity_kg",
            "quality_grade",
            "target_price_per_kg",
            "delivery_location",
            "required_date",
            "status",
            "notes",
            "created_at",
        ]
        read_only_fields = [
            "id",
            "buyer",
            "buyer_username",
            "buyer_county",
            "created_at",
        ]