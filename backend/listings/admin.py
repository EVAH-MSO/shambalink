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
