from django.conf import settings
from django.db import models


class DemandRequest(models.Model):
    class QualityGrade(models.TextChoices):
        GRADE_1 = "GRADE_1", "Grade 1"
        GRADE_2 = "GRADE_2", "Grade 2"
        STANDARD = "STANDARD", "Standard"

    class Status(models.TextChoices):
        OPEN = "OPEN", "Open"
        CLOSED = "CLOSED", "Closed"

    buyer = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="demand_requests",
    )
    produce_name = models.CharField(max_length=120)
    quantity_kg = models.DecimalField(max_digits=10, decimal_places=2)
    quality_grade = models.CharField(
        max_length=20,
        choices=QualityGrade.choices,
        default=QualityGrade.GRADE_1,
    )
    target_price_per_kg = models.DecimalField(max_digits=10, decimal_places=2)
    delivery_location = models.CharField(max_length=150)
    required_date = models.DateField()
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.OPEN,
    )
    notes = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return f"{self.produce_name} ({self.quantity_kg} kg) - {self.delivery_location}"