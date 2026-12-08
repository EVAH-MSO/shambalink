from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    class Role(models.TextChoices):
        FARMER = "FARMER", "Farmer"
        BUYER = "BUYER", "Buyer"
        AGGREGATOR = "AGGREGATOR", "Aggregator"
        ADMIN = "ADMIN", "Admin"

    role = models.CharField(
        max_length=20,
        choices=Role.choices,
        default=Role.FARMER,
    )
    phone_number = models.CharField(max_length=20, blank=True)
    county = models.CharField(max_length=100, default="Kirinyaga")
    is_verified = models.BooleanField(default=True)

    def __str__(self) -> str:
        return f"{self.username} ({self.get_role_display()})"