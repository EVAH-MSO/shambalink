from rest_framework import serializers

from accounts.models import User
from .models import Category, Listing, ListingImage, SavedListing


class FarmerInfoSerializer(serializers.ModelSerializer):
    farm_name = serializers.SerializerMethodField()
    profile_photo = serializers.SerializerMethodField()
    whatsapp = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = ["id", "username", "county", "phone_number", "role",
                  "farm_name", "profile_photo", "whatsapp"]

    def _profile(self, obj):
        return getattr(obj, "farm_profile", None)

    def get_farm_name(self, obj):
        p = self._profile(obj)
        return p.farm_name if p else ""

    def get_profile_photo(self, obj):
        p = self._profile(obj)
        if not p or not p.profile_photo:
            return None
        url = p.profile_photo.url
        req = self.context.get("request")
        return req.build_absolute_uri(url) if req else url

    def get_whatsapp(self, obj):
        p = self._profile(obj)
        return p.whatsapp if p else ""


class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = ["id", "name", "slug"]


class ListingImageSerializer(serializers.ModelSerializer):
    image = serializers.SerializerMethodField()

    class Meta:
        model = ListingImage
        fields = ["id", "image", "is_cover", "order"]

    def get_image(self, obj):
        req = self.context.get("request")
        return req.build_absolute_uri(obj.image.url) if req else obj.image.url


class ListingSerializer(serializers.ModelSerializer):
    farmer = FarmerInfoSerializer(read_only=True)
    category = CategorySerializer(read_only=True)
    category_id = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.all(), source="category",
        write_only=True, required=False, allow_null=True,
    )
    images = ListingImageSerializer(many=True, read_only=True)
    cover_image = serializers.SerializerMethodField()

    class Meta:
        model = Listing
        fields = [
            "id", "title", "description", "price_per_unit", "unit",
            "quantity_available", "quality_grade", "county", "location_detail",
            "is_organic", "available_from", "status", "created_at",
            "farmer", "category", "category_id", "images", "cover_image",
        ]
        read_only_fields = ["created_at"]

    def get_cover_image(self, obj):
        url = obj.cover_image
        if not url:
            return None
        req = self.context.get("request")
        return req.build_absolute_uri(url) if req else url


class ListingImageUploadSerializer(serializers.ModelSerializer):
    class Meta:
        model = ListingImage
        fields = ["id", "image", "is_cover", "order"]


class SavedListingSerializer(serializers.ModelSerializer):
    listing_detail = ListingSerializer(source="listing", read_only=True)

    class Meta:
        model = SavedListing
        fields = ["id", "listing", "listing_detail", "created_at"]
        read_only_fields = ["created_at"]
