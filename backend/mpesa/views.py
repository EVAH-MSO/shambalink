import uuid
from django.conf import settings
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated, AllowAny
from rest_framework.response import Response
from orders.models import Order
from .models import MpesaTransaction

@api_view(["POST"])
@permission_classes([IsAuthenticated])
def stk_push(request):
    try: order = Order.objects.get(id=request.data.get("order_id"), buyer=request.user)
    except Order.DoesNotExist: return Response({"detail":"Not found"}, status=404)
    if order.payment_status == "PAID": return Response({"detail":"Already paid"}, status=400)
    cid = f"STUB-{uuid.uuid4().hex[:16]}"
    txn = MpesaTransaction.objects.create(
        order=order, phone=request.data.get("phone",""), amount=order.total,
        checkout_request_id=cid, is_stub=True,
    )
    if getattr(settings, "MPESA_STUB_MODE", True):
        txn.result_code = "0"; txn.mpesa_receipt = f"STUB{cid[-8:].upper()}"; txn.save()
        order.payment_status = "PAID"; order.mpesa_receipt = txn.mpesa_receipt; order.save()
        return Response({"checkout_request_id":cid, "status":"SUCCESS", "mpesa_receipt":txn.mpesa_receipt})
    return Response({"checkout_request_id":cid, "status":"PENDING"})

@api_view(["GET"])
@permission_classes([AllowAny])
def status(request, checkout_id):
    try: txn = MpesaTransaction.objects.get(checkout_request_id=checkout_id)
    except MpesaTransaction.DoesNotExist: return Response({"detail":"Not found"}, status=404)
    return Response({"status":"SUCCESS" if txn.result_code=="0" else "PENDING", "mpesa_receipt":txn.mpesa_receipt})

@api_view(["POST"])
@permission_classes([AllowAny])
def callback(request):
    return Response({"ResultCode":0})
