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
    is_verified = models.BooleanField(default=False)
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


class SavedListing(models.Model):
    buyer = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="saved_listings"
    )
    listing = models.ForeignKey(Listing, on_delete=models.CASCADE, related_name="saved_by")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ("buyer", "listing")
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.buyer.username} saved {self.listing.title}"
