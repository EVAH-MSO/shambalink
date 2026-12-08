import os
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings")
import django
django.setup()

import requests
from django.core.files.base import ContentFile
from listings.models import Listing, ListingImage

PHOTOS = {
    "Tomatoes": "https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=900&q=80",
    "Potatoes": "https://images.unsplash.com/photo-1518977676601-b53f82aba655?w=900&q=80",
    "Kale":     "https://images.unsplash.com/photo-1524179091875-bf99a9a6af57?w=900&q=80",
    "Maize":    "https://images.unsplash.com/photo-1551754655-cd27e38d2076?w=900&q=80",
    "Cabbage":  "https://images.unsplash.com/photo-1594282486552-05b4d80fbb9f?w=900&q=80",
    "Onions":   "https://images.unsplash.com/photo-1518977956812-cd3dbadaaf31?w=900&q=80",
    "Carrots":  "https://images.unsplash.com/photo-1445282768818-728615cc910a?w=900&q=80",
    "Bananas":  "https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=900&q=80",
    "Beans":    "https://images.unsplash.com/photo-1551462147-ff29053bfc14?w=900&q=80",
    "Avocados": "https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=900&q=80",
}

ok = fail = 0
for listing in Listing.objects.select_related("category").all():
    if not listing.category:
        continue
    url = PHOTOS.get(listing.category.name)
    if not url:
        continue
    try:
        r = requests.get(url, timeout=20)
        r.raise_for_status()
    except Exception as e:
        print(f"  FAIL {listing.title}: {e}")
        fail += 1
        continue
    listing.images.all().delete()
    img = ListingImage(listing=listing, is_cover=True, order=0)
    img.image.save(f"{listing.id}_real.jpg", ContentFile(r.content), save=True)
    print(f"  OK   {listing.title}")
    ok += 1

print(f"\nDONE: {ok} ok, {fail} failed")
