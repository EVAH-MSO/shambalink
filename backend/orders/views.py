from decimal import Decimal
from rest_framework import generics, permissions
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework.exceptions import PermissionDenied
from .models import Order
from .serializers import OrderSerializer, CreateOrderSerializer

FEES = {"Nairobi":150,"Kiambu":200,"Nakuru":350,"Mombasa":500,"Kisumu":400}

class OrderListCreateView(generics.ListCreateAPIView):
    permission_classes = [permissions.IsAuthenticated]
    pagination_class = None
    def get_serializer_class(self):
        return OrderSerializer if self.request.method == "GET" else CreateOrderSerializer
    def get_queryset(self):
        return Order.objects.filter(buyer=self.request.user).select_related("listing","farmer","farmer__farm_profile")
    def create(self, request):
        if request.user.role != "BUYER": raise PermissionDenied("Buyers only.")
        ser = CreateOrderSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        d = ser.validated_data; listing = d["listing"]
        if listing.farmer == request.user: raise PermissionDenied("Own listing.")
        subtotal = listing.price_per_unit * d["quantity"]
        fee = Decimal(FEES.get(d.get("delivery_county",""),250)) if d["delivery_method"] == "DELIVERY" else Decimal(0)
        order = Order.objects.create(
            buyer=request.user, farmer=listing.farmer, listing=listing,
            listing_title=listing.title, quantity=d["quantity"], unit=listing.unit,
            unit_price=listing.price_per_unit, subtotal=subtotal, delivery_fee=fee,
            total=subtotal+fee, delivery_method=d["delivery_method"],
            delivery_county=d.get("delivery_county",""), delivery_address=d.get("delivery_address",""),
            payment_method=d["payment_method"], notes=d.get("notes",""),
        )
        return Response(OrderSerializer(order, context={"request":request}).data, status=201)

class ReceivedOrdersView(generics.ListAPIView):
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = OrderSerializer
    pagination_class = None
    def get_queryset(self):
        return Order.objects.filter(farmer=self.request.user).select_related("listing","buyer")

class OrderStatusUpdateView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    def patch(self, request, pk):
        try: order = Order.objects.get(pk=pk)
        except Order.DoesNotExist: return Response({"detail":"Not found"}, status=404)
        if order.farmer != request.user and order.buyer != request.user: raise PermissionDenied()
        new = request.data.get("status")
        if new not in {"PENDING","ACCEPTED","SHIPPED","DELIVERED","CANCELLED"}:
            return Response({"detail":"Invalid"}, status=400)
        if request.user == order.buyer and not (new == "CANCELLED" and order.status == "PENDING"):
            raise PermissionDenied()
        order.status = new; order.save()
        return Response(OrderSerializer(order, context={"request":request}).data)
