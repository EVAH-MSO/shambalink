from django.conf import settings
from django.db import models

class Order(models.Model):
    STATUS = [("PENDING","Pending"),("ACCEPTED","Accepted"),("SHIPPED","Shipped"),("DELIVERED","Delivered"),("CANCELLED","Cancelled")]
    buyer = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="orders_placed")
    farmer = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="orders_received")
    listing = models.ForeignKey("listings.Listing", on_delete=models.SET_NULL, null=True, related_name="orders")
    listing_title = models.CharField(max_length=120)
    quantity = models.DecimalField(max_digits=10, decimal_places=2)
    unit = models.CharField(max_length=10)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    subtotal = models.DecimalField(max_digits=10, decimal_places=2)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    total = models.DecimalField(max_digits=10, decimal_places=2)
    delivery_method = models.CharField(max_length=10, default="PICKUP")
    delivery_county = models.CharField(max_length=60, blank=True)
    delivery_address = models.TextField(blank=True)
    status = models.CharField(max_length=10, default="PENDING")
    payment_method = models.CharField(max_length=10, default="MPESA")
    payment_status = models.CharField(max_length=10, default="UNPAID")
    mpesa_receipt = models.CharField(max_length=40, blank=True)
    notes = models.TextField(blank=True)
    buyer_rated = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    class Meta:
        ordering = ["-created_at"]
