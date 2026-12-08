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
