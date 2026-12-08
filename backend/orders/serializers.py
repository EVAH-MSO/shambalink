from rest_framework import serializers
from listings.models import Listing
from .models import Order

class OrderSerializer(serializers.ModelSerializer):
    buyer_username = serializers.CharField(source="buyer.username", read_only=True)
    farmer_username = serializers.CharField(source="farmer.username", read_only=True)
    farmer_name = serializers.SerializerMethodField()
    listing_image = serializers.SerializerMethodField()
    class Meta:
        model = Order
        fields = "__all__"
        read_only_fields = ["buyer","farmer","listing_title","unit","unit_price","subtotal","total","status","payment_status","mpesa_receipt","buyer_rated","created_at","updated_at"]
    def get_farmer_name(self, obj):
        p = getattr(obj.farmer, "farm_profile", None)
        return p.farm_name if p else obj.farmer.username
    def get_listing_image(self, obj):
        if not obj.listing: return None
        img = obj.listing.images.first()
        if not img: return None
        req = self.context.get("request")
        return req.build_absolute_uri(img.image.url) if req else img.image.url

class CreateOrderSerializer(serializers.Serializer):
    listing_id = serializers.IntegerField()
    quantity = serializers.DecimalField(max_digits=10, decimal_places=2)
    delivery_method = serializers.ChoiceField(choices=["PICKUP","DELIVERY"])
    delivery_county = serializers.CharField(required=False, allow_blank=True)
    delivery_address = serializers.CharField(required=False, allow_blank=True)
    payment_method = serializers.ChoiceField(choices=["MPESA","COD"])
    notes = serializers.CharField(required=False, allow_blank=True)
    def validate(self, data):
        try: listing = Listing.objects.get(id=data["listing_id"], status="ACTIVE")
        except Listing.DoesNotExist: raise serializers.ValidationError("Listing not found or inactive.")
        if data["quantity"] <= 0: raise serializers.ValidationError("Quantity must be positive.")
        if data["quantity"] > listing.quantity_available: raise serializers.ValidationError("Not enough stock.")
        if data["delivery_method"] == "DELIVERY" and not data.get("delivery_address"):
            raise serializers.ValidationError("Delivery address required.")
        data["listing"] = listing
        return data
