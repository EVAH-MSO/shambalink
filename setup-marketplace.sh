#!/usr/bin/env bash
set -e

ROOT="$(pwd)"
BACKEND="$ROOT/backend"
FRONTEND="$ROOT/frontend"

if [ ! -d "$BACKEND" ] || [ ! -d "$FRONTEND" ]; then
  echo "❌  Run this from the shambalink/ folder (must contain backend/ and frontend/)."
  exit 1
fi

echo "🌱  ShambaLink Marketplace Setup"
echo "================================"

# ─────────────────────────────────────────────────────────────
# 1. BACKEND — listings app
# ─────────────────────────────────────────────────────────────
mkdir -p "$BACKEND/listings/migrations"
mkdir -p "$BACKEND/listings/management/commands"
touch "$BACKEND/listings/__init__.py"
touch "$BACKEND/listings/migrations/__init__.py"
touch "$BACKEND/listings/management/__init__.py"
touch "$BACKEND/listings/management/commands/__init__.py"

cat > "$BACKEND/listings/__init__.py" << 'EOF'
default_app_config = "listings.apps.ListingsConfig"
EOF

cat > "$BACKEND/listings/apps.py" << 'EOF'
from django.apps import AppConfig


class ListingsConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "listings"
EOF

cat > "$BACKEND/listings/models.py" << 'EOF'
from django.conf import settings
from django.db import models


class FarmerProfile(models.Model):
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="farm_profile",
    )
    farm_name = models.CharField(max_length=120, blank=True)
    bio = models.TextField(blank=True)
    profile_photo = models.ImageField(upload_to="farmers/", blank=True, null=True)
    whatsapp = models.CharField(max_length=20, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.user.username} - {self.farm_name or 'Farm'}"


class Category(models.Model):
    name = models.CharField(max_length=60, unique=True)
    slug = models.SlugField(unique=True)

    class Meta:
        verbose_name_plural = "categories"
        ordering = ["name"]

    def __str__(self):
        return self.name


class QualityGrade(models.TextChoices):
    GRADE_1 = "GRADE_1", "Grade 1"
    GRADE_2 = "GRADE_2", "Grade 2"
    STANDARD = "STANDARD", "Standard"


class Listing(models.Model):
    class Unit(models.TextChoices):
        KG = "KG", "kg"
        BUNCH = "BUNCH", "bunch"
        BAG = "BAG", "bag"
        CRATE = "CRATE", "crate"
        PIECE = "PIECE", "piece"

    class Status(models.TextChoices):
        ACTIVE = "ACTIVE", "Active"
        SOLD_OUT = "SOLD_OUT", "Sold out"
        PAUSED = "PAUSED", "Paused"

    farmer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="listings",
    )
    category = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="listings",
    )
    title = models.CharField(max_length=120)
    description = models.TextField(blank=True)
    price_per_unit = models.DecimalField(max_digits=10, decimal_places=2)
    unit = models.CharField(max_length=10, choices=Unit.choices, default=Unit.KG)
    quantity_available = models.DecimalField(max_digits=10, decimal_places=2)
    quality_grade = models.CharField(
        max_length=20, choices=QualityGrade.choices, default=QualityGrade.GRADE_1
    )
    county = models.CharField(max_length=60)
    location_detail = models.CharField(max_length=120, blank=True)
    is_organic = models.BooleanField(default=False)
    available_from = models.DateField(null=True, blank=True)
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.ACTIVE)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.title} by {self.farmer.username}"

    @property
    def cover_image(self):
        img = self.images.filter(is_cover=True).first() or self.images.first()
        return img.image.url if img else None


class ListingImage(models.Model):
    listing = models.ForeignKey(Listing, on_delete=models.CASCADE, related_name="images")
    image = models.ImageField(upload_to="listings/")
    is_cover = models.BooleanField(default=False)
    order = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["-is_cover", "order", "id"]
EOF

cat > "$BACKEND/listings/serializers.py" << 'EOF'
from rest_framework import serializers

from accounts.models import User
from .models import Category, Listing, ListingImage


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
EOF

cat > "$BACKEND/listings/permissions.py" << 'EOF'
from rest_framework.permissions import SAFE_METHODS, BasePermission


class IsFarmerOrReadOnly(BasePermission):
    def has_permission(self, request, view):
        if request.method in SAFE_METHODS:
            return True
        return request.user.is_authenticated and getattr(request.user, "role", None) == "FARMER"


class IsListingOwnerOrReadOnly(BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        return obj.farmer == request.user
EOF

cat > "$BACKEND/listings/views.py" << 'EOF'
from django.db.models import Q
from rest_framework import generics, permissions
from rest_framework.exceptions import PermissionDenied
from rest_framework.parsers import FormDataParser, MultiPartParser

from accounts.models import User
from .models import Category, Listing, ListingImage
from .permissions import IsFarmerOrReadOnly, IsListingOwnerOrReadOnly
from .serializers import (
    CategorySerializer,
    FarmerInfoSerializer,
    ListingImageUploadSerializer,
    ListingSerializer,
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
    parser_classes = [MultiPartParser, FormDataParser]

    def perform_create(self, serializer):
        listing_id = self.kwargs["pk"]
        listing = Listing.objects.get(pk=listing_id)
        if listing.farmer != self.request.user:
            raise PermissionDenied("Not your listing.")
        count = listing.images.count()
        serializer.save(listing=listing, is_cover=(count == 0), order=count)


class CategoryListView(generics.ListAPIView):
    serializer_class = CategorySerializer
    queryset = Category.objects.all()
    pagination_class = None


class FarmerListView(generics.ListAPIView):
    serializer_class = FarmerInfoSerializer
    pagination_class = None

    def get_queryset(self):
        return User.objects.filter(role="FARMER").select_related("farm_profile")


class FarmerDetailView(generics.RetrieveAPIView):
    serializer_class = FarmerInfoSerializer
    queryset = User.objects.filter(role="FARMER").select_related("farm_profile")
EOF

cat > "$BACKEND/listings/urls.py" << 'EOF'
from django.urls import path

from .views import (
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
]
EOF

cat > "$BACKEND/listings/admin.py" << 'EOF'
from django.contrib import admin
from .models import Category, FarmerProfile, Listing, ListingImage


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ("name", "slug")
    prepopulated_fields = {"slug": ("name",)}


class ListingImageInline(admin.TabularInline):
    model = ListingImage
    extra = 1


@admin.register(Listing)
class ListingAdmin(admin.ModelAdmin):
    list_display = ("title", "farmer", "category", "price_per_unit", "unit", "county", "status")
    list_filter = ("status", "quality_grade", "county", "category")
    search_fields = ("title", "description", "farmer__username")
    inlines = [ListingImageInline]


@admin.register(FarmerProfile)
class FarmerProfileAdmin(admin.ModelAdmin):
    list_display = ("user", "farm_name", "whatsapp")
EOF

# ─────────────────────────────────────────────────────────────
# 2. BACKEND — inquiries app
# ─────────────────────────────────────────────────────────────
mkdir -p "$BACKEND/inquiries/migrations"
touch "$BACKEND/inquiries/__init__.py"
touch "$BACKEND/inquiries/migrations/__init__.py"

cat > "$BACKEND/inquiries/__init__.py" << 'EOF'
default_app_config = "inquiries.apps.InquiriesConfig"
EOF

cat > "$BACKEND/inquiries/apps.py" << 'EOF'
from django.apps import AppConfig


class InquiriesConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "inquiries"
EOF

cat > "$BACKEND/inquiries/models.py" << 'EOF'
from django.conf import settings
from django.db import models

from listings.models import Listing


class Inquiry(models.Model):
    class Status(models.TextChoices):
        NEW = "NEW", "New"
        REPLIED = "REPLIED", "Replied"
        CLOSED = "CLOSED", "Closed"

    listing = models.ForeignKey(Listing, on_delete=models.CASCADE, related_name="inquiries")
    buyer = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="sent_inquiries"
    )
    message = models.TextField()
    quantity_needed = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    phone = models.CharField(max_length=20, blank=True)
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.NEW)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"Inquiry from {self.buyer.username} on {self.listing.title}"
EOF

cat > "$BACKEND/inquiries/serializers.py" << 'EOF'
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
EOF

cat > "$BACKEND/inquiries/views.py" << 'EOF'
from rest_framework import generics, permissions
from rest_framework.exceptions import PermissionDenied

from .models import Inquiry
from .serializers import InquirySerializer


class InquiryCreateListView(generics.ListCreateAPIView):
    serializer_class = InquirySerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return Inquiry.objects.filter(buyer=self.request.user).select_related(
            "listing", "listing__farmer", "listing__farmer__farm_profile", "buyer"
        )

    def perform_create(self, serializer):
        if self.request.user.role != "BUYER":
            raise PermissionDenied("Only buyers can send inquiries.")
        serializer.save(buyer=self.request.user)


class ReceivedInquiriesView(generics.ListAPIView):
    serializer_class = InquirySerializer
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return Inquiry.objects.filter(listing__farmer=self.request.user).select_related(
            "listing", "buyer"
        )
EOF

cat > "$BACKEND/inquiries/urls.py" << 'EOF'
from django.urls import path

from .views import InquiryCreateListView, ReceivedInquiriesView

urlpatterns = [
    path("inquiries/", InquiryCreateListView.as_view(), name="inquiry-list"),
    path("inquiries/received/", ReceivedInquiriesView.as_view(), name="inquiry-received"),
]
EOF

cat > "$BACKEND/inquiries/admin.py" << 'EOF'
from django.contrib import admin
from .models import Inquiry


@admin.register(Inquiry)
class InquiryAdmin(admin.ModelAdmin):
    list_display = ("listing", "buyer", "status", "created_at")
    list_filter = ("status",)
EOF

# ─────────────────────────────────────────────────────────────
# 3. BACKEND — patch settings.py + config/urls.py
# ─────────────────────────────────────────────────────────────
echo "🔧  Patching Django settings and URLs..."
python3 - << 'PY'
import os, re

settings_path = "backend/config/settings.py"
s = open(settings_path).read()

# Add apps to INSTALLED_APPS
if "'listings'" not in s and '"listings"' not in s:
    for pat in ["'demands'", '"demands"']:
        if pat in s:
            s = s.replace(pat, pat + ",\n    'listings',\n    'inquiries'", 1)
            break
    else:
        s = s.replace("INSTALLED_APPS = [", "INSTALLED_APPS = [\n    'listings',\n    'inquiries',", 1)

# Media files
if "MEDIA_URL" not in s:
    s += "\n\n# Media uploads\nMEDIA_URL = '/media/'\nMEDIA_ROOT = BASE_DIR / 'media'\n"
open(settings_path, "w").write(s)
print("  ✓ settings.py updated")

urls_path = "backend/config/urls.py"
u = open(urls_path).read()

if "from django.conf import settings" not in u:
    u = "from django.conf import settings\nfrom django.conf.urls.static import static\n" + u

added = False
for q in ["'", '"']:
    old = f"path({q}api/demands/{q}, include({q}demands.urls{q})),"
    if old in u:
        new = old + f"\n    path({q}api/{q}, include({q}listings.urls{q})),\n    path({q}api/{q}, include({q}inquiries.urls{q})),"
        u = u.replace(old, new, 1)
        added = True
        break
if not added and "listings.urls" not in u:
    # Fallback: append inside urlpatterns by matching the closing bracket
    u = re.sub(r"(urlpatterns\s*=\s*\[.*?)(\])",
               r"\1    path('api/', include('listings.urls')),\n    path('api/', include('inquiries.urls')),\n\2",
               u, flags=re.S)

if "static(settings.MEDIA_URL" not in u:
    u += "\nurlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)\n"

open(urls_path, "w").write(u)
print("  ✓ urls.py updated")
PY

# ─────────────────────────────────────────────────────────────
# 4. BACKEND — seed command
# ─────────────────────────────────────────────────────────────
cat > "$BACKEND/listings/management/commands/seed_data.py" << 'EOF'
"""
Seed 10 farmers, 5 buyers, categories, listings (with generated images), and inquiries.
Idempotent: safe to re-run.
"""
from io import BytesIO

from django.core.files.base import ContentFile
from django.core.management.base import BaseCommand
from django.db import transaction
from PIL import Image, ImageDraw, ImageFont

from accounts.models import User
from inquiries.models import Inquiry
from listings.models import Category, FarmerProfile, Listing, ListingImage

# name, slug, hex colour, sample listings [(title, price, unit, quantity, grade)]
PRODUCE = [
    ("Tomatoes", "tomatoes", "#dc2626", [
        ("Fresh Roma Tomatoes", 80, "KG", 500, "GRADE_1"),
        ("Sun-Ripened Tomatoes", 70, "KG", 300, "STANDARD"),
    ]),
    ("Potatoes", "potatoes", "#a16207", [
        ("Shangi Potatoes", 50, "KG", 1000, "GRADE_1"),
        ("Red Potatoes", 45, "KG", 800, "GRADE_2"),
    ]),
    ("Kale", "kale", "#15803d", [
        ("Fresh Sukuma Wiki", 20, "BUNCH", 400, "GRADE_1"),
    ]),
    ("Maize", "maize", "#facc15", [
        ("Dry Yellow Maize", 60, "KG", 2000, "GRADE_1"),
        ("Fresh Green Maize", 25, "PIECE", 1500, "STANDARD"),
    ]),
    ("Cabbage", "cabbage", "#65a30d", [
        ("Fresh Cabbage Heads", 40, "PIECE", 600, "GRADE_1"),
    ]),
    ("Onions", "onions", "#9333ea", [
        ("Red Onions", 100, "KG", 700, "GRADE_1"),
        ("White Onions", 90, "KG", 500, "GRADE_2"),
    ]),
    ("Carrots", "carrots", "#ea580c", [
        ("Sweet Carrots", 70, "KG", 400, "GRADE_1"),
    ]),
    ("Bananas", "bananas", "#fbbf24", [
        ("Sweet Bananas", 300, "BUNCH", 200, "GRADE_1"),
    ]),
    ("Beans", "beans", "#92400e", [
        ("Rosecoco Beans", 120, "KG", 300, "GRADE_1"),
        ("Yellow Beans", 110, "KG", 250, "STANDARD"),
    ]),
    ("Avocados", "avocados", "#166534", [
        ("Hass Avocados", 150, "KG", 350, "GRADE_1"),
    ]),
]

FARMERS = [
    ("john_mwangi", "john@shambalink.ke", "0712000001", "Kiambu", "Mwangi Family Farm", "Tomatoes", "Expert tomato grower with 15 years experience."),
    ("mary_wanjiru", "mary@shambalink.ke", "0712000002", "Nyandarua", "Wanjiru Gardens", "Potatoes", "Third-generation potato farmers from Nyandarua."),
    ("peter_otieno", "peter@shambalink.ke", "0712000003", "Kisumu", "Otieno Fresh Produce", "Kale", "Organic sukuma wiki grown by the lake."),
    ("grace_njeri", "grace@shambalink.ke", "0712000004", "Nakuru", "Njeri Grains", "Maize", "Bulk maize supplier for millers and traders."),
    ("david_kipchoge", "david@shambalink.ke", "0712000005", "Uasin Gishu", "Kipchoge Farm", "Cabbage", "Large cabbage producer in the Rift Valley."),
    ("sarah_achieng", "sarah@shambalink.ke", "0712000006", "Kajiado", "Achieng Onion Farm", "Onions", "Premium onions, hand-picked and sorted."),
    ("james_kamau", "james@shambalink.ke", "0712000007", "Nyeri", "Kamau Agrovet", "Carrots", "Sweet, crunchy carrots from Nyeri highlands."),
    ("lucy_mutua", "lucy@shambalink.ke", "0712000008", "Meru", "Mutua Banana Estate", "Bananas", "Sweet bananas delivered fresh daily."),
    ("samuel_korir", "samuel@shambalink.ke", "0712000009", "Uasin Gishu", "Korir Beans Farm", "Beans", "Rosecoco and yellow beans in bulk."),
    ("esther_wanjiku", "esther@shambalink.ke", "0712000010", "Muranga", "Wanjiku Avocado Farm", "Avocados", "Export-grade Hass avocados."),
]

BUYERS = [
    ("alice_buyer", "alice@buyer.ke", "0722000001", "Nairobi"),
    ("bob_buyer", "bob@buyer.ke", "0722000002", "Mombasa"),
    ("charlie_buyer", "charlie@buyer.ke", "0722000003", "Kisumu"),
    ("diana_buyer", "diana@buyer.ke", "0722000004", "Nakuru"),
    ("edward_buyer", "edward@buyer.ke", "0722000005", "Eldoret"),
]


def make_image(text, colour, size=(900, 700)):
    """Generate a coloured placeholder PNG with centred white text."""
    img = Image.new("RGB", size, colour)
    draw = ImageDraw.Draw(img)
    font = None
    for path in [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "arialbd.ttf",
        "arial.ttf",
    ]:
        try:
            font = ImageFont.truetype(path, 80)
            break
        except (IOError, OSError):
            continue
    if font is None:
        try:
            font = ImageFont.load_default(size=80)
        except TypeError:
            font = ImageFont.load_default()

    bbox = draw.textbbox((0, 0), text, font=font)
    w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
    draw.text(((size[0] - w) / 2, (size[1] - h) / 2 - 40), text, fill="white", font=font)
    draw.text(((size[0] - 260) / 2, size[1] - 160), "ShambaLink", fill="#ffffffaa", font=font)

    buf = BytesIO()
    img.save(buf, format="PNG")
    return ContentFile(buf.getvalue(), name=f"{text.lower().replace(' ', '_')}.png")


class Command(BaseCommand):
    help = "Seed farmers, buyers, categories, listings with images, and inquiries."

    @transaction.atomic
    def handle(self, *args, **opts):
        self.stdout.write("🌾  Seeding ShambaLink marketplace...")

        # Categories
        cats = {}
        for name, slug, colour, listings in PRODUCE:
            cat, _ = Category.objects.get_or_create(name=name, defaults={"slug": slug})
            cats[name] = cat

        # Buyers
        buyers = {}
        for username, email, phone, county in BUYERS:
            u, created = User.objects.get_or_create(
                username=username,
                defaults={"email": email, "phone_number": phone,
                          "county": county, "role": "BUYER"},
            )
            if created:
                u.set_password("password123")
                u.save()
            buyers[username] = u

        # Farmers + listings
        produce_by_name = {p[0]: p for p in PRODUCE}
        for username, email, phone, county, farm_name, crop, bio in FARMERS:
            farmer, created = User.objects.get_or_create(
                username=username,
                defaults={"email": email, "phone_number": phone,
                          "county": county, "role": "FARMER"},
            )
            if created:
                farmer.set_password("password123")
                farmer.save()
            FarmerProfile.objects.get_or_create(
                user=farmer,
                defaults={"farm_name": farm_name, "bio": bio,
                          "whatsapp": phone},
            )

            crop_data = produce_by_name[crop]
            cat = cats[crop]
            colour = crop_data[2]
            for title, price, unit, qty, grade in crop_data[3]:
                listing, l_created = Listing.objects.get_or_create(
                    farmer=farmer, title=title,
                    defaults={
                        "category": cat,
                        "description": f"{title} from {farm_name}. {bio}",
                        "price_per_unit": price,
                        "unit": unit,
                        "quantity_available": qty,
                        "quality_grade": grade,
                        "county": county,
                        "location_detail": f"{county}",
                        "is_organic": username == "peter_otieno",
                        "status": "ACTIVE",
                    },
                )
                if l_created and not listing.images.exists():
                    img = make_image(title, colour)
                    ListingImage.objects.create(
                        listing=listing, image=img, is_cover=True, order=0
                    )
                    # second angle image
                    img2 = make_image(title + " (2)", colour)
                    ListingImage.objects.create(
                        listing=listing, image=img2, is_cover=False, order=1
                    )

        # Sample inquiries
        sample = [
            ("alice_buyer", "Fresh Roma Tomatoes", "Hi, I need 50kg delivered to Nairobi CBD tomorrow."),
            ("bob_buyer", "Shangi Potatoes", "Can you do 200kg weekly? What's your best price?"),
            ("charlie_buyer", "Fresh Sukuma Wiki", "I run a restaurant, need 30 bunches weekly."),
            ("diana_buyer", "Dry Yellow Maize", "Please quote 500kg delivered to Nakuru."),
            ("edward_buyer", "Hass Avocados", "Looking for 100kg export-grade. WhatsApp me."),
        ]
        for buyer_name, listing_title, message in sample:
            listing = Listing.objects.filter(title=listing_title).first()
            buyer = buyers.get(buyer_name)
            if listing and buyer:
                Inquiry.objects.get_or_create(
                    listing=listing, buyer=buyer,
                    defaults={"message": message, "phone": buyer.phone_number},
                )

        self.stdout.write(self.style.SUCCESS(
            f"✅  Done: {len(FARMERS)} farmers, {len(BUYERS)} buyers, "
            f"{Listing.objects.count()} listings, {Inquiry.objects.count()} inquiries."
        ))
EOF

# ─────────────────────────────────────────────────────────────
# 5. BACKEND — install Pillow, migrate, seed
# ─────────────────────────────────────────────────────────────
echo "📦  Installing Pillow and running migrations..."
PY_BIN="python3"
if [ -x "$BACKEND/venv/bin/python" ]; then PY_BIN="$BACKEND/venv/bin/python"; fi
if [ -x "$BACKEND/.venv/bin/python" ]; then PY_BIN="$BACKEND/.venv/bin/python"; fi

"$PY_BIN" -m pip install --quiet Pillow
cd "$BACKEND"
"$PY_BIN" manage.py makemigrations listings inquiries
"$PY_BIN" manage.py migrate
"$PY_BIN" manage.py seed_data
cd "$ROOT"

# ─────────────────────────────────────────────────────────────
# 6. FRONTEND — types
# ─────────────────────────────────────────────────────────────
mkdir -p "$FRONTEND/src/types" "$FRONTEND/src/api" "$FRONTEND/src/components" "$FRONTEND/src/pages"

cat > "$FRONTEND/src/types/listing.ts" << 'EOF'
export type Unit = "KG" | "BUNCH" | "BAG" | "CRATE" | "PIECE";
export type QualityGrade = "GRADE_1" | "GRADE_2" | "STANDARD";
export type ListingStatus = "ACTIVE" | "SOLD_OUT" | "PAUSED";

export interface Category {
  id: number;
  name: string;
  slug: string;
}

export interface FarmerInfo {
  id: number;
  username: string;
  county: string;
  phone_number: string;
  role: string;
  farm_name: string;
  profile_photo: string | null;
  whatsapp: string;
}

export interface ListingImage {
  id: number;
  image: string;
  is_cover: boolean;
  order: number;
}

export interface Listing {
  id: number;
  title: string;
  description: string;
  price_per_unit: string;
  unit: Unit;
  quantity_available: string;
  quality_grade: QualityGrade;
  county: string;
  location_detail: string;
  is_organic: boolean;
  available_from: string | null;
  status: ListingStatus;
  created_at: string;
  farmer: FarmerInfo;
  category: Category | null;
  images: ListingImage[];
  cover_image: string | null;
}

export interface CreateListingPayload {
  title: string;
  description?: string;
  price_per_unit: string;
  unit: Unit;
  quantity_available: string;
  quality_grade: QualityGrade;
  county: string;
  location_detail?: string;
  is_organic?: boolean;
  category_id?: number | null;
}
EOF

cat > "$FRONTEND/src/types/inquiry.ts" << 'EOF'
import type { Listing } from "./listing";

export interface Inquiry {
  id: number;
  listing: number;
  listing_detail: Listing;
  buyer: number;
  buyer_username: string;
  message: string;
  quantity_needed: string | null;
  phone: string;
  status: "NEW" | "REPLIED" | "CLOSED";
  created_at: string;
}

export interface CreateInquiryPayload {
  listing: number;
  message: string;
  quantity_needed?: string;
  phone?: string;
}
EOF

# ─────────────────────────────────────────────────────────────
# 7. FRONTEND — API modules
# ─────────────────────────────────────────────────────────────
cat > "$FRONTEND/src/api/listings.ts" << 'EOF'
import api from "./client";
import type { Category, CreateListingPayload, FarmerInfo, Listing } from "../types/listing";

export const API_ORIGIN = "http://127.0.0.1:8000";

export const imageUrl = (url: string | null | undefined) => {
  if (!url) return "";
  return url.startsWith("http") ? url : `${API_ORIGIN}${url}`;
};

export const fetchCategories = async (): Promise<Category[]> => {
  const { data } = await api.get<Category[]>("/categories/");
  return data;
};

export const fetchListings = async (params: Record<string, string> = {}): Promise<Listing[]> => {
  const { data } = await api.get<Listing[]>("/listings/", { params });
  return data;
};

export const fetchListing = async (id: number | string): Promise<Listing> => {
  const { data } = await api.get<Listing>(`/listings/${id}/`);
  return data;
};

export const fetchMyListings = async (): Promise<Listing[]> => {
  const { data } = await api.get<Listing[]>("/listings/mine/");
  return data;
};

export const createListing = async (payload: CreateListingPayload): Promise<Listing> => {
  const { data } = await api.post<Listing>("/listings/", payload);
  return data;
};

export const uploadListingImage = async (listingId: number, file: File) => {
  const form = new FormData();
  form.append("image", file);
  const { data } = await api.post(`/listings/${listingId}/images/`, form);
  return data;
};

export const fetchFarmers = async (): Promise<FarmerInfo[]> => {
  const { data } = await api.get<FarmerInfo[]>("/farmers/");
  return data;
};

export const fetchFarmer = async (id: number | string): Promise<FarmerInfo> => {
  const { data } = await api.get<FarmerInfo>(`/farmers/${id}/`);
  return data;
};
EOF

cat > "$FRONTEND/src/api/inquiries.ts" << 'EOF'
import api from "./client";
import type { CreateInquiryPayload, Inquiry } from "../types/inquiry";

export const createInquiry = async (payload: CreateInquiryPayload): Promise<Inquiry> => {
  const { data } = await api.post<Inquiry>("/inquiries/", payload);
  return data;
};

export const fetchMyInquiries = async (): Promise<Inquiry[]> => {
  const { data } = await api.get<Inquiry[]>("/inquiries/");
  return data;
};

export const fetchReceivedInquiries = async (): Promise<Inquiry[]> => {
  const { data } = await api.get<Inquiry[]>("/inquiries/received/");
  return data;
};
EOF

# ─────────────────────────────────────────────────────────────
# 8. FRONTEND — styles.css
# ─────────────────────────────────────────────────────────────
cat > "$FRONTEND/src/styles.css" << 'EOF'
:root {
  --green-50:#f0fdf4; --green-100:#dcfce7; --green-500:#22c55e;
  --green-600:#16a34a; --green-700:#15803d; --green-800:#166534;
  --gray-50:#f9fafb; --gray-100:#f3f4f6; --gray-200:#e5e7eb;
  --gray-300:#d1d5db; --gray-500:#6b7280; --gray-700:#374151; --gray-900:#111827;
  --amber-500:#f59e0b; --amber-600:#d97706;
  --radius:12px;
  --shadow-sm:0 1px 2px rgba(0,0,0,.05);
  --shadow-md:0 4px 12px rgba(0,0,0,.08);
  --shadow-lg:0 20px 40px rgba(0,0,0,.12);
}
*{box-sizing:border-box;margin:0;padding:0}
html,body,#root{min-height:100%}
body{font-family:'Inter',-apple-system,BlinkMacSystemFont,'Segoe UI',system-ui,sans-serif;background:var(--gray-50);color:var(--gray-900);line-height:1.5;-webkit-font-smoothing:antialiased}
a{color:inherit;text-decoration:none}
button{font:inherit;cursor:pointer;border:none;background:none}
img{display:block;max-width:100%}
input,textarea,select{font:inherit;border:1px solid var(--gray-300);border-radius:8px;padding:.65rem .85rem;width:100%;background:#fff;outline:none;transition:border-color .15s,box-shadow .15s}
input:focus,textarea:focus,select:focus{border-color:var(--green-500);box-shadow:0 0 0 3px rgba(34,197,94,.15)}
label{display:block;font-size:.85rem;font-weight:600;color:var(--gray-700);margin-bottom:.35rem}

/* Navbar */
.nav{position:sticky;top:0;z-index:50;background:#fff;border-bottom:1px solid var(--gray-200)}
.nav-inner{max-width:1200px;margin:0 auto;padding:.9rem 1.25rem;display:flex;align-items:center;gap:1.5rem}
.nav-logo{font-size:1.4rem;font-weight:800;color:var(--green-700);display:flex;align-items:center;gap:.5rem}
.nav-links{display:flex;gap:1.25rem;flex:1}
.nav-links a{font-weight:500;color:var(--gray-700);transition:color .15s}
.nav-links a:hover{color:var(--green-700)}
.nav-actions{display:flex;gap:.5rem;align-items:center}

/* Buttons */
.btn{display:inline-flex;align-items:center;justify-content:center;gap:.5rem;padding:.65rem 1.15rem;border-radius:10px;font-weight:600;transition:all .15s;border:1px solid transparent}
.btn-primary{background:var(--green-600);color:#fff}
.btn-primary:hover{background:var(--green-700)}
.btn-secondary{background:var(--gray-100);color:var(--gray-900)}
.btn-secondary:hover{background:var(--gray-200)}
.btn-outline{background:#fff;border-color:var(--gray-300);color:var(--gray-900)}
.btn-outline:hover{border-color:var(--green-600);color:var(--green-700)}
.btn-ghost{color:var(--gray-700);padding:.5rem .75rem}
.btn-ghost:hover{color:var(--green-700)}
.btn-block{width:100%}
.btn-sm{padding:.4rem .75rem;font-size:.85rem}
.btn-danger{background:#dc2626;color:#fff}
.btn-danger:hover{background:#b91c1c}

/* Layout */
.container{max-width:1200px;margin:0 auto;padding:1.5rem 1.25rem}
.page{min-height:calc(100vh - 64px)}

/* Hero */
.hero{position:relative;background:linear-gradient(135deg,#15803d 0%,#16a34a 50%,#22c55e 100%);color:#fff;padding:4rem 1.25rem 5rem;text-align:center;overflow:hidden}
.hero h1{font-size:clamp(2rem,5vw,3.25rem);font-weight:800;letter-spacing:-.02em;margin-bottom:1rem}
.hero p{font-size:1.15rem;opacity:.92;max-width:600px;margin:0 auto 2rem}
.hero-search{max-width:640px;margin:0 auto;display:flex;gap:.5rem;background:#fff;padding:.35rem;border-radius:14px;box-shadow:var(--shadow-lg)}
.hero-search input{flex:1;border:none;padding:.75rem 1rem;background:transparent}
.hero-search input:focus{box-shadow:none}

/* Section headings */
.section-title{font-size:1.5rem;font-weight:800;margin-bottom:1rem;letter-spacing:-.01em}
.section-sub{color:var(--gray-500);margin-bottom:1.5rem}

/* Category chips */
.chips{display:flex;flex-wrap:wrap;gap:.5rem;margin:1.5rem 0}
.chip{display:inline-flex;align-items:center;gap:.4rem;padding:.5rem 1rem;background:#fff;border:1px solid var(--gray-200);border-radius:999px;font-weight:500;font-size:.9rem;transition:all .15s;color:var(--gray-700)}
.chip:hover,.chip.active{background:var(--green-600);color:#fff;border-color:var(--green-600)}

/* Listing grid */
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:1.25rem}
.card{background:#fff;border-radius:var(--radius);overflow:hidden;box-shadow:var(--shadow-sm);border:1px solid var(--gray-200);transition:all .2s;display:flex;flex-direction:column}
.card:hover{box-shadow:var(--shadow-lg);transform:translateY(-2px)}
.card-img{aspect-ratio:4/3;background:var(--gray-100);overflow:hidden;position:relative}
.card-img img{width:100%;height:100%;object-fit:cover;transition:transform .4s}
.card:hover .card-img img{transform:scale(1.05)}
.card-body{padding:1rem;flex:1;display:flex;flex-direction:column;gap:.35rem}
.card-title{font-size:1rem;font-weight:700;color:var(--gray-900);line-height:1.3}
.card-meta{font-size:.85rem;color:var(--gray-500);display:flex;align-items:center;gap:.35rem}
.card-price{font-size:1.2rem;font-weight:800;color:var(--green-700);margin-top:auto;padding-top:.5rem}
.card-price span{font-size:.8rem;font-weight:500;color:var(--gray-500)}

/* Badges */
.badge{display:inline-flex;align-items:center;padding:.2rem .55rem;border-radius:999px;font-size:.72rem;font-weight:700;text-transform:uppercase;letter-spacing:.03em}
.badge-green{background:var(--green-100);color:var(--green-800)}
.badge-amber{background:#fef3c7;color:#92400e}
.badge-gray{background:var(--gray-100);color:var(--gray-700)}

/* Market page */
.market-layout{display:grid;grid-template-columns:260px 1fr;gap:2rem;align-items:start}
@media (max-width:768px){.market-layout{grid-template-columns:1fr}}
.filters{background:#fff;border:1px solid var(--gray-200);border-radius:var(--radius);padding:1.25rem;position:sticky;top:80px;display:flex;flex-direction:column;gap:1rem}
.filters h3{font-size:.9rem;font-weight:700;text-transform:uppercase;color:var(--gray-500);letter-spacing:.05em}

/* Detail */
.detail-grid{display:grid;grid-template-columns:1.5fr 1fr;gap:2rem;align-items:start}
@media (max-width:900px){.detail-grid{grid-template-columns:1fr}}
.gallery{display:flex;flex-direction:column;gap:.75rem}
.gallery-main{aspect-ratio:4/3;background:var(--gray-100);border-radius:var(--radius);overflow:hidden}
.gallery-main img{width:100%;height:100%;object-fit:cover}
.gallery-thumbs{display:flex;gap:.5rem;flex-wrap:wrap}
.gallery-thumb{width:80px;height:80px;border-radius:8px;overflow:hidden;cursor:pointer;border:2px solid transparent;opacity:.7;transition:all .15s}
.gallery-thumb:hover,.gallery-thumb.active{opacity:1;border-color:var(--green-600)}
.gallery-thumb img{width:100%;height:100%;object-fit:cover}
.sticky-side{position:sticky;top:80px;display:flex;flex-direction:column;gap:1rem}

/* Forms & auth */
.auth-wrap{max-width:420px;margin:3rem auto;padding:2rem;background:#fff;border-radius:16px;box-shadow:var(--shadow-lg);border:1px solid var(--gray-200)}
.auth-wrap h2{margin-bottom:.5rem;font-size:1.5rem}
.auth-wrap .sub{color:var(--gray-500);margin-bottom:1.5rem;font-size:.9rem}
.form-group{margin-bottom:1rem}

/* Empty state */
.empty{text-align:center;padding:3rem 1rem;color:var(--gray-500)}
.empty h3{font-size:1.15rem;color:var(--gray-900);margin-bottom:.5rem}

/* Inquiry inbox row */
.inquiry-row{background:#fff;border:1px solid var(--gray-200);border-radius:12px;padding:1rem;display:flex;gap:1rem;align-items:flex-start}
.inquiry-row + .inquiry-row{margin-top:.75rem}

/* Utility */
.flex{display:flex}.between{justify-content:space-between}.items-center{align-items:center}
.gap-2{gap:.5rem}.gap-4{gap:1rem}
.mt-2{margin-top:.5rem}.mt-4{margin-top:1rem}.mb-4{margin-bottom:1rem}
.text-sm{font-size:.875rem}.text-xs{font-size:.75rem}
.muted{color:var(--gray-500)}
.font-bold{font-weight:700}
.hidden{display:none}
EOF

# ─────────────────────────────────────────────────────────────
# 9. FRONTEND — components
# ─────────────────────────────────────────────────────────────
cat > "$FRONTEND/src/components/Navbar.tsx" << 'EOF'
import { Link, useNavigate } from "react-router-dom";
import { useAuth } from "../context/AuthContext";

export default function Navbar() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();

  const handleLogout = () => {
    logout();
    navigate("/");
  };

  return (
    <nav className="nav">
      <div className="nav-inner">
        <Link to="/" className="nav-logo">🌱 ShambaLink</Link>
        <div className="nav-links">
          <Link to="/market">Market</Link>
          <Link to="/farmers">Farmers</Link>
          {user?.role === "FARMER" && <Link to="/farmer">My Farm</Link>}
          {user?.role === "BUYER" && <Link to="/buyer">Inquiries</Link>}
        </div>
        <div className="nav-actions">
          {user ? (
            <>
              <span className="text-sm muted hidden-mobile">
                Hi, <strong>{user.username}</strong>
              </span>
              <button className="btn btn-ghost btn-sm" onClick={handleLogout}>Sign out</button>
            </>
          ) : (
            <>
              <Link to="/login" className="btn btn-ghost btn-sm">Log in</Link>
              <Link to="/register" className="btn btn-primary btn-sm">Sign up</Link>
            </>
          )}
        </div>
      </div>
    </nav>
  );
}
EOF

cat > "$FRONTEND/src/components/ListingCard.tsx" << 'EOF'
import { Link } from "react-router-dom";
import type { Listing } from "../types/listing";
import { imageUrl } from "../api/listings";

export default function ListingCard({ listing }: { listing: Listing }) {
  return (
    <Link to={`/listings/${listing.id}`} className="card">
      <div className="card-img">
        {listing.cover_image ? (
          <img src={imageUrl(listing.cover_image)} alt={listing.title} />
        ) : (
          <div style={{ display: "grid", placeItems: "center", height: "100%", color: "#94a3b8" }}>
            No image
          </div>
        )}
        {listing.is_organic && (
          <span className="badge badge-green" style={{ position: "absolute", top: 10, left: 10 }}>
            Organic
          </span>
        )}
      </div>
      <div className="card-body">
        <div className="card-title">{listing.title}</div>
        <div className="card-meta">📍 {listing.county}</div>
        <div className="card-meta">👨‍🌾 {listing.farmer.farm_name || listing.farmer.username}</div>
        <div className="card-price">
          KES {Number(listing.price_per_unit).toLocaleString()}
          <span> / {listing.unit.toLowerCase()}</span>
        </div>
      </div>
    </Link>
  );
}
EOF

cat > "$FRONTEND/src/components/SearchBar.tsx" << 'EOF'
import { useState } from "react";

export default function SearchBar({
  value,
  onSearch,
  placeholder = "Search produce...",
}: {
  value: string;
  onSearch: (q: string) => void;
  placeholder?: string;
}) {
  const [q, setQ] = useState(value);
  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        onSearch(q.trim());
      }}
      style={{ display: "flex", gap: ".5rem", width: "100%" }}
    >
      <input
        value={q}
        onChange={(e) => setQ(e.target.value)}
        placeholder={placeholder}
      />
      <button className="btn btn-primary" type="submit">Search</button>
    </form>
  );
}
EOF

cat > "$FRONTEND/src/components/FarmerCard.tsx" << 'EOF'
import { Link } from "react-router-dom";
import type { FarmerInfo } from "../types/listing";
import { imageUrl } from "../api/listings";

export default function FarmerCard({ farmer }: { farmer: FarmerInfo }) {
  return (
    <div className="card" style={{ padding: "1.25rem", textAlign: "center" }}>
      <div
        style={{
          width: 80, height: 80, borderRadius: "50%", overflow: "hidden",
          margin: "0 auto .75rem", background: "#e5e7eb",
          display: "grid", placeItems: "center",
        }}
      >
        {farmer.profile_photo ? (
          <img
            src={imageUrl(farmer.profile_photo)}
            alt={farmer.username}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
          />
        ) : (
          <span style={{ fontSize: "2rem" }}>👨‍🌾</span>
        )}
      </div>
      <div className="font-bold">{farmer.farm_name || farmer.username}</div>
      <div className="text-sm muted mt-2">📍 {farmer.county}</div>
      <Link to={`/farmers/${farmer.id}`} className="btn btn-outline btn-sm mt-4" style={{ width: "100%" }}>
        View Farm
      </Link>
    </div>
  );
}
EOF

# ─────────────────────────────────────────────────────────────
# 10. FRONTEND — pages
# ─────────────────────────────────────────────────────────────
cat > "$FRONTEND/src/pages/HomePage.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { fetchCategories, fetchFarmers, fetchListings } from "../api/listings";
import type { Category, FarmerInfo, Listing } from "../types/listing";
import ListingCard from "../components/ListingCard";
import FarmerCard from "../components/FarmerCard";

export default function HomePage() {
  const [listings, setListings] = useState<Listing[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [farmers, setFarmers] = useState<FarmerInfo[]>([]);
  const [q, setQ] = useState("");
  const navigate = useNavigate();

  useEffect(() => {
    fetchListings().then(setListings).catch(console.error);
    fetchCategories().then(setCategories).catch(console.error);
    fetchFarmers().then((f) => setFarmers(f.slice(0, 4))).catch(console.error);
  }, []);

  return (
    <div className="page">
      <section className="hero">
        <h1>Fresh produce, straight from the farm</h1>
        <p>Connect directly with Kenyan farmers. Search, browse, and contact — no middlemen.</p>
        <form
          className="hero-search"
          onSubmit={(e) => {
            e.preventDefault();
            navigate(`/market?search=${encodeURIComponent(q.trim())}`);
          }}
        >
          <input
            value={q}
            onChange={(e) => setQ(e.target.value)}
            placeholder="Try 'tomatoes', 'maize', or 'Kajiado'"
          />
          <button className="btn btn-primary" type="submit">Search</button>
        </form>
      </section>

      <div className="container">
        <div className="chips">
          {categories.map((c) => (
            <Link key={c.id} to={`/market?category=${c.slug}`} className="chip">
              {c.name}
            </Link>
          ))}
        </div>

        <h2 className="section-title">Featured listings</h2>
        <p className="section-sub">Fresh from farms across Kenya</p>
        <div className="grid">
          {listings.slice(0, 8).map((l) => <ListingCard key={l.id} listing={l} />)}
        </div>
        <div className="mt-4" style={{ textAlign: "center" }}>
          <Link to="/market" className="btn btn-outline">Browse all listings →</Link>
        </div>

        {farmers.length > 0 && (
          <>
            <h2 className="section-title mt-4" style={{ marginTop: "3rem" }}>Meet the farmers</h2>
            <p className="section-sub">Real people, real produce</p>
            <div className="grid">
              {farmers.map((f) => <FarmerCard key={f.id} farmer={f} />)}
            </div>
          </>
        )}
      </div>
    </div>
  );
}
EOF

cat > "$FRONTEND/src/pages/MarketPage.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { useSearchParams } from "react-router-dom";
import { fetchCategories, fetchListings } from "../api/listings";
import type { Category, Listing } from "../types/listing";
import ListingCard from "../components/ListingCard";
import SearchBar from "../components/SearchBar";

export default function MarketPage() {
  const [params, setParams] = useSearchParams();
  const [listings, setListings] = useState<Listing[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [loading, setLoading] = useState(false);

  const search = params.get("search") || "";
  const category = params.get("category") || "";
  const county = params.get("county") || "";

  useEffect(() => {
    fetchCategories().then(setCategories).catch(console.error);
  }, []);

  useEffect(() => {
    setLoading(true);
    const query: Record<string, string> = {};
    for (const [k, v] of params.entries()) if (v) query[k] = v;
    fetchListings(query)
      .then(setListings)
      .finally(() => setLoading(false));
  }, [params]);

  const setFilter = (key: string, value: string) => {
    const next = new URLSearchParams(params);
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next);
  };

  return (
    <div className="page container">
      <h1 className="section-title">Marketplace</h1>
      <p className="section-sub">Find fresh produce from verified farmers</p>

      <div className="mb-4">
        <SearchBar value={search} onSearch={(q) => setFilter("search", q)} />
      </div>

      <div className="market-layout">
        <aside className="filters">
          <h3>Category</h3>
          <select value={category} onChange={(e) => setFilter("category", e.target.value)}>
            <option value="">All categories</option>
            {categories.map((c) => (
              <option key={c.id} value={c.slug}>{c.name}</option>
            ))}
          </select>

          <h3>County</h3>
          <input
            value={county}
            onChange={(e) => setFilter("county", e.target.value)}
            placeholder="e.g. Kiambu"
          />

          <h3>Grade</h3>
          <select value={params.get("grade") || ""} onChange={(e) => setFilter("grade", e.target.value)}>
            <option value="">Any grade</option>
            <option value="GRADE_1">Grade 1</option>
            <option value="GRADE_2">Grade 2</option>
            <option value="STANDARD">Standard</option>
          </select>

          <button
            className="btn btn-secondary btn-sm"
            onClick={() => setParams(new URLSearchParams())}
          >
            Clear filters
          </button>
        </aside>

        <main>
          {loading ? (
            <div className="empty"><h3>Loading…</h3></div>
          ) : listings.length === 0 ? (
            <div className="empty">
              <h3>No listings found</h3>
              <p>Try a different search or clear the filters.</p>
            </div>
          ) : (
            <>
              <p className="muted text-sm mb-4">{listings.length} listing{listings.length === 1 ? "" : "s"}</p>
              <div className="grid">
                {listings.map((l) => <ListingCard key={l.id} listing={l} />)}
              </div>
            </>
          )}
        </main>
      </div>
    </div>
  );
}
EOF

cat > "$FRONTEND/src/pages/ListingDetailPage.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { Link, useParams } from "react-router-dom";
import { fetchListing, imageUrl } from "../api/listings";
import { createInquiry } from "../api/inquiries";
import type { Listing } from "../types/listing";
import { useAuth } from "../context/AuthContext";

export default function ListingDetailPage() {
  const { id } = useParams();
  const { user } = useAuth();
  const [listing, setListing] = useState<Listing | null>(null);
  const [activeImg, setActiveImg] = useState<string>("");
  const [showForm, setShowForm] = useState(false);
  const [message, setMessage] = useState("");
  const [quantity, setQuantity] = useState("");
  const [sending, setSending] = useState(false);
  const [sent, setSent] = useState(false);

  useEffect(() => {
    if (id) {
      fetchListing(id).then((l) => {
        setListing(l);
        setActiveImg(l.images[0]?.image || l.cover_image || "");
      });
    }
  }, [id]);

  const sendInquiry = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!listing) return;
    setSending(true);
    try {
      await createInquiry({
        listing: listing.id,
        message,
        quantity_needed: quantity || undefined,
        phone: user?.phone_number || "",
      });
      setSent(true);
      setShowForm(false);
    } catch (err: any) {
      alert(err?.response?.data?.detail || "Could not send. Please log in as a buyer.");
    } finally {
      setSending(false);
    }
  };

  if (!listing) return <div className="container"><div className="empty">Loading…</div></div>;

  const farmer = listing.farmer;

  return (
    <div className="page container">
      <div className="detail-grid">
        <div>
          <div className="gallery">
            <div className="gallery-main">
              {activeImg && <img src={imageUrl(activeImg)} alt={listing.title} />}
            </div>
            {listing.images.length > 1 && (
              <div className="gallery-thumbs">
                {listing.images.map((img) => (
                  <div
                    key={img.id}
                    className={`gallery-thumb ${activeImg === img.image ? "active" : ""}`}
                    onClick={() => setActiveImg(img.image)}
                  >
                    <img src={imageUrl(img.image)} alt="" />
                  </div>
                ))}
              </div>
            )}
          </div>

          <h1 className="section-title mt-4" style={{ marginTop: "1.5rem" }}>{listing.title}</h1>
          <div className="card-meta mb-4">📍 {listing.county} {listing.location_detail && `· ${listing.location_detail}`}</div>

          <div className="flex gap-2 mb-4" style={{ flexWrap: "wrap" }}>
            <span className="badge badge-green">{listing.quality_grade.replace("_", " ")}</span>
            {listing.is_organic && <span className="badge badge-green">Organic</span>}
            <span className="badge badge-gray">{listing.quantity_available} {listing.unit.toLowerCase()} available</span>
          </div>

          {listing.description && (
            <p style={{ color: "var(--gray-700)", lineHeight: 1.7 }}>{listing.description}</p>
          )}
        </div>

        <aside className="sticky-side">
          <div className="card" style={{ padding: "1.5rem" }}>
            <div className="card-price" style={{ fontSize: "1.8rem", marginTop: 0 }}>
              KES {Number(listing.price_per_unit).toLocaleString()}
              <span> / {listing.unit.toLowerCase()}</span>
            </div>
            <div className="text-sm muted mt-2 mb-4">Available from {listing.county}</div>

            {sent ? (
              <div className="badge badge-green" style={{ padding: ".75rem 1rem", display: "block", textAlign: "center" }}>
                ✓ Inquiry sent!
              </div>
            ) : (
              <button
                className="btn btn-primary btn-block"
                onClick={() => {
                  if (!user) { window.location.href = "/login"; return; }
                  if (user.role !== "BUYER") { alert("Only buyers can send inquiries."); return; }
                  setShowForm(true);
                }}
              >
                Message farmer
              </button>
            )}

            {farmer.whatsapp && (
              <a
                href={`https://wa.me/${farmer.whatsapp.replace(/\D/g, "")}`}
                target="_blank" rel="noreferrer"
                className="btn btn-outline btn-block mt-2"
              >
                💬 WhatsApp
              </a>
            )}
          </div>

          <div className="card" style={{ padding: "1.5rem", textAlign: "center" }}>
            <div style={{ fontSize: "2.5rem" }}>👨‍🌾</div>
            <div className="font-bold">{farmer.farm_name || farmer.username}</div>
            <div className="text-sm muted mt-2">{farmer.county}</div>
            <Link to={`/farmers/${farmer.id}`} className="btn btn-outline btn-sm mt-4" style={{ width: "100%" }}>
              View farm profile
            </Link>
          </div>
        </aside>
      </div>

      {showForm && (
        <div
          style={{ position: "fixed", inset: 0, background: "rgba(0,0,0,.5)", zIndex: 100, display: "grid", placeItems: "center", padding: "1rem" }}
          onClick={() => setShowForm(false)}
        >
          <form
            className="auth-wrap"
            style={{ margin: 0, width: "100%" }}
            onClick={(e) => e.stopPropagation()}
            onSubmit={sendInquiry}
          >
            <h2>Contact {farmer.farm_name || farmer.username}</h2>
            <p className="sub">Tell them what you need</p>
            <div className="form-group">
              <label>Quantity needed ({listing.unit.toLowerCase()})</label>
              <input value={quantity} onChange={(e) => setQuantity(e.target.value)} placeholder="e.g. 50" />
            </div>
            <div className="form-group">
              <label>Message</label>
              <textarea
                value={message} onChange={(e) => setMessage(e.target.value)}
                rows={4} placeholder="Hi, I'd like to order…" required
              />
            </div>
            <div className="flex gap-2">
              <button type="button" className="btn btn-secondary" style={{ flex: 1 }} onClick={() => setShowForm(false)}>Cancel</button>
              <button type="submit" className="btn btn-primary" style={{ flex: 1 }} disabled={sending}>
                {sending ? "Sending…" : "Send inquiry"}
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
EOF

cat > "$FRONTEND/src/pages/FarmerProfilePage.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { useParams } from "react-router-dom";
import { fetchFarmer, fetchListings, imageUrl } from "../api/listings";
import type { FarmerInfo, Listing } from "../types/listing";
import ListingCard from "../components/ListingCard";

export default function FarmerProfilePage() {
  const { id } = useParams();
  const [farmer, setFarmer] = useState<FarmerInfo | null>(null);
  const [listings, setListings] = useState<Listing[]>([]);

  useEffect(() => {
    if (!id) return;
    fetchFarmer(id).then(setFarmer).catch(console.error);
    fetchListings().then((all) => setListings(all.filter((l) => l.farmer.id === Number(id)))).catch(console.error);
  }, [id]);

  if (!farmer) return <div className="container"><div className="empty">Loading…</div></div>;

  return (
    <div className="page container">
      <div className="card" style={{ padding: "2rem", textAlign: "center", marginBottom: "2rem" }}>
        <div style={{ width: 100, height: 100, borderRadius: "50%", overflow: "hidden", margin: "0 auto 1rem", background: "#e5e7eb", display: "grid", placeItems: "center" }}>
          {farmer.profile_photo ? (
            <img src={imageUrl(farmer.profile_photo)} alt={farmer.username} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
          ) : <span style={{ fontSize: "3rem" }}>👨‍🌾</span>}
        </div>
        <h1 style={{ fontSize: "1.75rem", fontWeight: 800 }}>{farmer.farm_name || farmer.username}</h1>
        <div className="text-sm muted mt-2">📍 {farmer.county}</div>
        {farmer.whatsapp && (
          <a href={`https://wa.me/${farmer.whatsapp.replace(/\D/g, "")}`} target="_blank" rel="noreferrer"
             className="btn btn-primary btn-sm mt-4">
            💬 Contact on WhatsApp
          </a>
        )}
      </div>

      <h2 className="section-title">Active listings</h2>
      {listings.length === 0 ? (
        <div className="empty"><h3>No active listings</h3></div>
      ) : (
        <div className="grid">
          {listings.map((l) => <ListingCard key={l.id} listing={l} />)}
        </div>
      )}
    </div>
  );
}
EOF

cat > "$FRONTEND/src/pages/FarmerDashboard.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { Navigate, Link } from "react-router-dom";
import { useAuth } from "../context/AuthContext";
import {
  createListing, fetchCategories, fetchMyListings, imageUrl, uploadListingImage,
} from "../api/listings";
import { fetchReceivedInquiries } from "../api/inquiries";
import type { Category, CreateListingPayload, Listing } from "../types/listing";
import type { Inquiry } from "../types/inquiry";

export default function FarmerDashboard() {
  const { user } = useAuth();
  const [tab, setTab] = useState<"listings" | "new" | "inquiries">("listings");
  const [listings, setListings] = useState<Listing[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [inquiries, setInquiries] = useState<Inquiry[]>([]);

  useEffect(() => {
    if (user?.role !== "FARMER") return;
    fetchMyListings().then(setListings).catch(console.error);
    fetchCategories().then(setCategories).catch(console.error);
    fetchReceivedInquiries().then(setInquiries).catch(console.error);
  }, [user]);

  if (!user) return <Navigate to="/login" replace />;
  if (user.role !== "FARMER") return <Navigate to="/dashboard" replace />;

  return (
    <div className="page container">
      <h1 className="section-title">My Farm</h1>
      <p className="section-sub">Manage your listings and inquiries</p>

      <div className="chips">
        <button className={`chip ${tab === "listings" ? "active" : ""}`} onClick={() => setTab("listings")}>My Listings</button>
        <button className={`chip ${tab === "new" ? "active" : ""}`} onClick={() => setTab("new")}>+ New Listing</button>
        <button className={`chip ${tab === "inquiries" ? "active" : ""}`} onClick={() => setTab("inquiries")}>Inquiries ({inquiries.length})</button>
      </div>

      {tab === "listings" && (
        listings.length === 0 ? (
          <div className="empty">
            <h3>No listings yet</h3>
            <p>Create your first listing to start selling.</p>
            <button className="btn btn-primary mt-4" onClick={() => setTab("new")}>Post a listing</button>
          </div>
        ) : (
          <div className="grid">
            {listings.map((l) => (
              <div key={l.id} className="card">
                <div className="card-img">
                  {l.cover_image && <img src={imageUrl(l.cover_image)} alt={l.title} />}
                </div>
                <div className="card-body">
                  <div className="card-title">{l.title}</div>
                  <div className="card-meta">KES {Number(l.price_per_unit).toLocaleString()} / {l.unit.toLowerCase()}</div>
                  <span className="badge badge-green" style={{ marginTop: ".5rem" }}>{l.status}</span>
                </div>
              </div>
            ))}
          </div>
        )
      )}

      {tab === "new" && <NewListingForm categories={categories} onCreated={(l) => { setListings([l, ...listings]); setTab("listings"); }} />}

      {tab === "inquiries" && (
        inquiries.length === 0 ? (
          <div className="empty"><h3>No inquiries yet</h3></div>
        ) : (
          inquiries.map((q) => (
            <div key={q.id} className="inquiry-row">
              <div style={{ flex: 1 }}>
                <div className="font-bold">{q.buyer_username} <span className="muted text-sm">→ {q.listing_detail.title}</span></div>
                <div className="text-sm mt-2">{q.message}</div>
                {q.quantity_needed && <div className="text-sm muted mt-2">Wants {q.quantity_needed} {q.listing_detail.unit.toLowerCase()}</div>}
                {q.phone && <div className="text-sm muted mt-2">📞 {q.phone}</div>}
                <div className="text-xs muted mt-2">{new Date(q.created_at).toLocaleString()}</div>
              </div>
            </div>
          ))
        )
      )}
    </div>
  );
}

function NewListingForm({ categories, onCreated }: { categories: Category[]; onCreated: (l: Listing) => void }) {
  const [form, setForm] = useState<CreateListingPayload>({
    title: "", description: "", price_per_unit: "", unit: "KG",
    quantity_available: "", quality_grade: "GRADE_1", county: "",
    location_detail: "", is_organic: false, category_id: null,
  });
  const [files, setFiles] = useState<File[]>([]);
  const [saving, setSaving] = useState(false);

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    try {
      const created = await createListing(form);
      for (const f of files) await uploadListingImage(created.id, f);
      onCreated(created);
    } catch (err: any) {
      alert(err?.response?.data?.detail || "Could not save listing.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <form onSubmit={submit} className="card" style={{ padding: "1.5rem", maxWidth: 700 }}>
      <div className="form-group">
        <label>Title *</label>
        <input required value={form.title} onChange={(e) => setForm({ ...form, title: e.target.value })} placeholder="e.g. Fresh Roma Tomatoes" />
      </div>
      <div className="form-group">
        <label>Category</label>
        <select value={form.category_id ?? ""} onChange={(e) => setForm({ ...form, category_id: e.target.value ? Number(e.target.value) : null })}>
          <option value="">Choose a category</option>
          {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
        </select>
      </div>
      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: "1rem" }}>
        <div className="form-group">
          <label>Price (KES) *</label>
          <input required type="number" step="0.01" value={form.price_per_unit} onChange={(e) => setForm({ ...form, price_per_unit: e.target.value })} />
        </div>
        <div className="form-group">
          <label>Unit</label>
          <select value={form.unit} onChange={(e) => setForm({ ...form, unit: e.target.value as any })}>
            <option value="KG">kg</option><option value="BUNCH">bunch</option>
            <option value="BAG">bag</option><option value="CRATE">crate</option>
            <option value="PIECE">piece</option>
          </select>
        </div>
        <div className="form-group">
          <label>Quantity available *</label>
          <input required type="number" step="0.01" value={form.quantity_available} onChange={(e) => setForm({ ...form, quantity_available: e.target.value })} />
        </div>
        <div className="form-group">
          <label>Quality grade</label>
          <select value={form.quality_grade} onChange={(e) => setForm({ ...form, quality_grade: e.target.value as any })}>
            <option value="GRADE_1">Grade 1</option>
            <option value="GRADE_2">Grade 2</option>
            <option value="STANDARD">Standard</option>
          </select>
        </div>
        <div className="form-group">
          <label>County *</label>
          <input required value={form.county} onChange={(e) => setForm({ ...form, county: e.target.value })} />
        </div>
        <div className="form-group">
          <label>Location detail</label>
          <input value={form.location_detail} onChange={(e) => setForm({ ...form, location_detail: e.target.value })} placeholder="e.g. near Isinya" />
        </div>
      </div>
      <div className="form-group">
        <label>Description</label>
        <textarea rows={3} value={form.description} onChange={(e) => setForm({ ...form, description: e.target.value })} />
      </div>
      <div className="form-group" style={{ display: "flex", alignItems: "center", gap: ".5rem" }}>
        <input type="checkbox" style={{ width: "auto" }} checked={form.is_organic} onChange={(e) => setForm({ ...form, is_organic: e.target.checked })} />
        <label style={{ margin: 0 }}>Organic</label>
      </div>
      <div className="form-group">
        <label>Photos</label>
        <input type="file" accept="image/*" multiple onChange={(e) => setFiles(Array.from(e.target.files || []))} />
        {files.length > 0 && <div className="text-sm muted mt-2">{files.length} file(s) selected</div>}
      </div>
      <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? "Saving…" : "Publish listing"}</button>
    </form>
  );
}
EOF

cat > "$FRONTEND/src/pages/BuyerDashboard.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { Navigate, Link } from "react-router-dom";
import { useAuth } from "../context/AuthContext";
import { fetchMyInquiries } from "../api/inquiries";
import type { Inquiry } from "../types/inquiry";

export default function BuyerDashboard() {
  const { user } = useAuth();
  const [inquiries, setInquiries] = useState<Inquiry[]>([]);

  useEffect(() => {
    if (user?.role !== "BUYER") return;
    fetchMyInquiries().then(setInquiries).catch(console.error);
  }, [user]);

  if (!user) return <Navigate to="/login" replace />;
  if (user.role !== "BUYER") return <Navigate to="/dashboard" replace />;

  return (
    <div className="page container">
      <h1 className="section-title">My Inquiries</h1>
      <p className="section-sub">Messages you've sent to farmers</p>

      {inquiries.length === 0 ? (
        <div className="empty">
          <h3>No inquiries yet</h3>
          <p>Browse the marketplace and message a farmer.</p>
          <Link to="/market" className="btn btn-primary mt-4">Go to marketplace</Link>
        </div>
      ) : (
        inquiries.map((q) => (
          <div key={q.id} className="inquiry-row">
            <div style={{ flex: 1 }}>
              <div className="font-bold">
                <Link to={`/listings/${q.listing}`}>{q.listing_detail.title}</Link>
                <span className="badge badge-amber" style={{ marginLeft: ".5rem" }}>{q.status}</span>
              </div>
              <div className="text-sm muted mt-2">
                To: {q.listing_detail.farmer.farm_name || q.listing_detail.farmer.username}
              </div>
              <div className="text-sm mt-2">{q.message}</div>
              <div className="text-xs muted mt-2">{new Date(q.created_at).toLocaleString()}</div>
            </div>
          </div>
        ))
      )}
    </div>
  );
}
EOF

cat > "$FRONTEND/src/pages/FarmersListPage.tsx" << 'EOF'
import { useEffect, useState } from "react";
import { fetchFarmers } from "../api/listings";
import type { FarmerInfo } from "../types/listing";
import FarmerCard from "../components/FarmerCard";

export default function FarmersListPage() {
  const [farmers, setFarmers] = useState<FarmerInfo[]>([]);
  useEffect(() => { fetchFarmers().then(setFarmers).catch(console.error); }, []);
  return (
    <div className="page container">
      <h1 className="section-title">Farmers</h1>
      <p className="section-sub">Meet the growers on ShambaLink</p>
      <div className="grid">
        {farmers.map((f) => <FarmerCard key={f.id} farmer={f} />)}
      </div>
    </div>
  );
}
EOF

# ─────────────────────────────────────────────────────────────
# 11. FRONTEND — rewrite App.tsx
# ─────────────────────────────────────────────────────────────
cat > "$FRONTEND/src/App.tsx" << 'EOF'
import "./styles.css";
import { BrowserRouter, Route, Routes } from "react-router-dom";
import { AuthProvider } from "./context/AuthContext";
import ProtectedRoute from "./components/ProtectedRoute";
import Navbar from "./components/Navbar";

import HomePage from "./pages/HomePage";
import MarketPage from "./pages/MarketPage";
import ListingDetailPage from "./pages/ListingDetailPage";
import FarmerProfilePage from "./pages/FarmerProfilePage";
import FarmersListPage from "./pages/FarmersListPage";
import FarmerDashboard from "./pages/FarmerDashboard";
import BuyerDashboard from "./pages/BuyerDashboard";
import LoginPage from "./pages/LoginPage";
import RegisterPage from "./pages/RegisterPage";
import DashboardPage from "./pages/DashboardPage";
import DemandsPage from "./pages/DemandsPage";

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Navbar />
        <Routes>
          <Route path="/" element={<HomePage />} />
          <Route path="/market" element={<MarketPage />} />
          <Route path="/listings/:id" element={<ListingDetailPage />} />
          <Route path="/farmers" element={<FarmersListPage />} />
          <Route path="/farmers/:id" element={<FarmerProfilePage />} />
          <Route path="/login" element={<LoginPage />} />
          <Route path="/register" element={<RegisterPage />} />
          <Route path="/dashboard" element={<ProtectedRoute><DashboardPage /></ProtectedRoute>} />
          <Route path="/farmer" element={<ProtectedRoute><FarmerDashboard /></ProtectedRoute>} />
          <Route path="/buyer" element={<ProtectedRoute><BuyerDashboard /></ProtectedRoute>} />
          <Route path="/demands" element={<ProtectedRoute><DemandsPage /></ProtectedRoute>} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
EOF

echo ""
echo "✅  Setup complete!"
echo ""
echo "🚀  Start both servers:"
echo "    Backend:  cd backend && python manage.py runserver"
echo "    Frontend: cd frontend && npm run dev"
echo ""
echo "🔐  Seeded logins (password: password123)"
echo "    Farmers: john_mwangi, mary_wanjiru, peter_otieno, ..."
echo "    Buyers:  alice_buyer, bob_buyer, charlie_buyer, ..."
echo ""