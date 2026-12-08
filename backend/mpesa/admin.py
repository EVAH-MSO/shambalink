from django.contrib import admin
from .models import MpesaTransaction
@admin.register(MpesaTransaction)
class MpesaAdmin(admin.ModelAdmin):
    list_display = ("id","order","amount","phone","result_code","mpesa_receipt","is_stub")
