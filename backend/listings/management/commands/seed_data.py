"""
Seed 10 farmers, 5 buyers, categories, listings (with generated images), and inquiries.
Idempotent: safe to re-run.
"""
from io import BytesIO

from django.core.files.base import ContentFile
from django.core.management.base import BaseCommand
from django.db import transaction
from PIL import Image, ImageDraw, ImageFont

from accounts.models import User
from inquiries.models import Inquiry
from listings.models import Category, FarmerProfile, Listing, ListingImage

PRODUCE = [
  ("Tomatoes", "tomatoes", "#dc2626", [
    ("Fresh Roma Tomatoes", 80, "KG", 500, "GRADE_1"),
    ("Sun-Ripened Tomatoes", 70, "KG", 300, "STANDARD"),
  ]),
  ("Potatoes", "potatoes", "#a16207", [
    ("Shangi Potatoes", 50, "KG", 1000, "GRADE_1"),
    ("Red Potatoes", 45, "KG", 800, "GRADE_2"),
  ]),
  ("Kale", "kale", "#15803d", [
    ("Fresh Sukuma Wiki", 20, "BUNCH", 400, "GRADE_1"),
  ]),
  ("Maize", "maize", "#facc15", [
    ("Dry Yellow Maize", 60, "KG", 2000, "GRADE_1"),
    ("Fresh Green Maize", 25, "PIECE", 1500, "STANDARD"),
  ]),
  ("Cabbage", "cabbage", "#65a30d", [
    ("Fresh Cabbage Heads", 40, "PIECE", 600, "GRADE_1"),
  ]),
  ("Onions", "onions", "#9333ea", [
    ("Red Onions", 100, "KG", 700, "GRADE_1"),
    ("White Onions", 90, "KG", 500, "GRADE_2"),
  ]),
  ("Carrots", "carrots", "#ea580c", [
    ("Sweet Carrots", 70, "KG", 400, "GRADE_1"),
  ]),
  ("Bananas", "bananas", "#fbbf24", [
    ("Sweet Bananas", 300, "BUNCH", 200, "GRADE_1"),
  ]),
  ("Beans", "beans", "#92400e", [
    ("Rosecoco Beans", 120, "KG", 300, "GRADE_1"),
    ("Yellow Beans", 110, "KG", 250, "STANDARD"),
  ]),
  ("Avocados", "avocados", "#166534", [
    ("Hass Avocados", 150, "KG", 350, "GRADE_1"),
  ]),
]

FARMERS = [
  ("john_mwangi", "john@shambalink.ke", "0712000001", "Kiambu", "Mwangi Family Farm", "Tomatoes", "Expert tomato grower with 15 years experience."),
  ("mary_wanjiru", "mary@shambalink.ke", "0712000002", "Nyandarua", "Wanjiru Gardens", "Potatoes", "Third-generation potato farmers from Nyandarua."),
  ("peter_otieno", "peter@shambalink.ke", "0712000003", "Kisumu", "Otieno Fresh Produce", "Kale", "Organic sukuma wiki grown by the lake."),
  ("grace_njeri", "grace@shambalink.ke", "0712000004", "Nakuru", "Njeri Grains", "Maize", "Bulk maize supplier for millers and traders."),
  ("david_kipchoge", "david@shambalink.ke", "0712000005", "Uasin Gishu", "Kipchoge Farm", "Cabbage", "Large cabbage producer in the Rift Valley."),
  ("sarah_achieng", "sarah@shambalink.ke", "0712000006", "Kajiado", "Achieng Onion Farm", "Onions", "Premium onions, hand-picked and sorted."),
  ("james_kamau", "james@shambalink.ke", "0712000007", "Nyeri", "Kamau Agrovet", "Carrots", "Sweet, crunchy carrots from Nyeri highlands."),
  ("lucy_mutua", "lucy@shambalink.ke", "0712000008", "Meru", "Mutua Banana Estate", "Bananas", "Sweet bananas delivered fresh daily."),
  ("samuel_korir", "samuel@shambalink.ke", "0712000009", "Uasin Gishu", "Korir Beans Farm", "Beans", "Rosecoco and yellow beans in bulk."),
  ("esther_wanjiku", "esther@shambalink.ke", "0712000010", "Muranga", "Wanjiku Avocado Farm", "Avocados", "Export-grade Hass avocados."),
]

BUYERS = [
  ("alice_buyer", "alice@buyer.ke", "0722000001", "Nairobi"),
  ("bob_buyer", "bob@buyer.ke", "0722000002", "Mombasa"),
  ("charlie_buyer", "charlie@buyer.ke", "0722000003", "Kisumu"),
  ("diana_buyer", "diana@buyer.ke", "0722000004", "Nakuru"),
  ("edward_buyer", "edward@buyer.ke", "0722000005", "Eldoret"),
]


def make_image(text, colour, size=(900, 700)):
  """Generate a coloured placeholder PNG with centred white text."""
  img = Image.new("RGB", size, colour)
  draw = ImageDraw.Draw(img)
  font = None
  for path in [
    "C:/Windows/Fonts/arialbd.ttf",
    "C:/Windows/Fonts/arial.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "arialbd.ttf",
    "arial.ttf",
  ]:
    try:
      font = ImageFont.truetype(path, 80)
      break
    except (IOError, OSError):
      continue
  if font is None:
    try:
      font = ImageFont.load_default(size=80)
    except TypeError:
      font = ImageFont.load_default()

  bbox = draw.textbbox((0, 0), text, font=font)
  w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
  draw.text(((size[0] - w) / 2, (size[1] - h) / 2 - 40), text, fill="white", font=font)
  draw.text(((size[0] - 260) / 2, size[1] - 160), "ShambaLink", fill="white", font=font)

  buf = BytesIO()
  img.save(buf, format="PNG")
  return ContentFile(buf.getvalue(), name=f"{text.lower().replace(' ', '_')}.png")


class Command(BaseCommand):
  help = "Seed farmers, buyers, categories, listings with images, and inquiries."

  @transaction.atomic
  def handle(self, *args, **opts):
    self.stdout.write(" Seeding ShambaLink marketplace...")

    cats = {}
    for name, slug, colour, listings in PRODUCE:
      cat, _ = Category.objects.get_or_create(name=name, defaults={"slug": slug})
      cats[name] = cat

    buyers = {}
    for username, email, phone, county in BUYERS:
      u, created = User.objects.get_or_create(
        username=username,
        defaults={"email": email, "phone_number": phone,
             "county": county, "role": "BUYER"},
      )
      if created:
        u.set_password("password123")
        u.save()
      buyers[username] = u

    produce_by_name = {p[0]: p for p in PRODUCE}
    for username, email, phone, county, farm_name, crop, bio in FARMERS:
      farmer, created = User.objects.get_or_create(
        username=username,
        defaults={"email": email, "phone_number": phone,
             "county": county, "role": "FARMER"},
      )
      if created:
        farmer.set_password("password123")
        farmer.save()
      FarmerProfile.objects.get_or_create(
        user=farmer,
        defaults={"farm_name": farm_name, "bio": bio, "whatsapp": phone},
      )

      crop_data = produce_by_name[crop]
      cat = cats[crop]
      colour = crop_data[2]
      for title, price, unit, qty, grade in crop_data[3]:
        listing, l_created = Listing.objects.get_or_create(
          farmer=farmer, title=title,
          defaults={
            "category": cat,
            "description": f"{title} from {farm_name}. {bio}",
            "price_per_unit": price,
            "unit": unit,
            "quantity_available": qty,
            "quality_grade": grade,
            "county": county,
            "location_detail": county,
            "is_organic": username == "peter_otieno",
            "status": "ACTIVE",
          },
        )
        if l_created and not listing.images.exists():
          ListingImage.objects.create(
            listing=listing, image=make_image(title, colour),
            is_cover=True, order=0,
          )
          ListingImage.objects.create(
            listing=listing, image=make_image(title + " 2", colour),
            is_cover=False, order=1,
          )

    sample = [
      ("alice_buyer", "Fresh Roma Tomatoes", "Hi, I need 50kg delivered to Nairobi CBD tomorrow."),
      ("bob_buyer", "Shangi Potatoes", "Can you do 200kg weekly? What's your best price?"),
      ("charlie_buyer", "Fresh Sukuma Wiki", "I run a restaurant, need 30 bunches weekly."),
      ("diana_buyer", "Dry Yellow Maize", "Please quote 500kg delivered to Nakuru."),
      ("edward_buyer", "Hass Avocados", "Looking for 100kg export-grade. WhatsApp me."),
    ]
    for buyer_name, listing_title, message in sample:
      listing = Listing.objects.filter(title=listing_title).first()
      buyer = buyers.get(buyer_name)
      if listing and buyer:
        Inquiry.objects.get_or_create(
          listing=listing, buyer=buyer,
          defaults={"message": message, "phone": buyer.phone_number},
        )

    self.stdout.write(self.style.SUCCESS(
      f" Done: {len(FARMERS)} farmers, {len(BUYERS)} buyers, "
      f"{Listing.objects.count()} listings, {Inquiry.objects.count()} inquiries."
    ))