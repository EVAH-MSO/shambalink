from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/auth/", include("accounts.urls")),
    path("api/demands/", include("demands.urls")),
    path("api/", include("listings.urls")),
    path("api/", include("inquiries.urls")),
    path("api/", include("mpesa.urls")),
    path("api/", include("reviews.urls")),
    path("api/", include("orders.urls")),
]
urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
