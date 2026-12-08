import { useEffect, useState } from "react";
import { Link, useParams } from "react-router-dom";
import { fetchListing, imageUrl } from "../api/listings";
import { createInquiry } from "../api/inquiries";
import { saveListing, fetchSaved, unsaveListing } from "../api/saved";
import type { Listing } from "../types/listing";
import { useAuth } from "../context/AuthContext";

export default function ListingDetailPage() {
 const { id } = useParams();
 const { user } = useAuth();
 const [listing, setListing] = useState<Listing | null>(null);
 const [activeImg, setActiveImg] = useState<string>("");
 const [showForm, setShowForm] = useState(false);
 const [message, setMessage] = useState("");
 const [quantity, setQuantity] = useState("");
 const [sending, setSending] = useState(false);
 const [sent, setSent] = useState(false);
 const [isSaved, setIsSaved] = useState(false);
 const [savedId, setSavedId] = useState<number | null>(null);

 useEffect(() => {
  if (id) {
   fetchListing(id).then((l) => {
    setListing(l);
    setActiveImg(l.images[0]?.image || l.cover_image || "");
   });
  }
 }, [id]);

 useEffect(() => {
  if (!id || !user || user.role !== "BUYER") return;
  fetchSaved().then((items) => {
   const match = items.find((s) => s.listing === Number(id));
   if (match) { setIsSaved(true); setSavedId(match.id); }
  }).catch(console.error);
 }, [id, user]);

 const toggleSave = async () => {
  if (!listing) return;
  if (!user) { window.location.href = "/login"; return; }
  if (user.role !== "BUYER") { alert("Only buyers can save listings."); return; }
  if (isSaved && savedId) {
   await unsaveListing(savedId);
   setIsSaved(false); setSavedId(null);
  } else {
   await saveListing(listing.id);
   setIsSaved(true);
   const items = await fetchSaved();
   const m = items.find((s) => s.listing === listing.id);
   if (m) setSavedId(m.id);
  }
 };

 const sendInquiry = async (e: React.FormEvent) => {
  e.preventDefault();
  if (!listing) return;
  setSending(true);
  try {
   await createInquiry({
    listing: listing.id,
    message,
    quantity_needed: quantity || undefined,
    phone: user?.phone_number || "",
   });
   setSent(true);
   setShowForm(false);
  } catch (err: any) {
   alert(err?.response?.data?.detail || "Could not send. Please log in as a buyer.");
  } finally {
   setSending(false);
  }
 };

 if (!listing) return <div className="container"><div className="empty">Loading…</div></div>;

 const farmer = listing.farmer;

 return (
  <div className="page container">
   <div className="detail-grid">
    <div>
     <div className="gallery">
      <div className="gallery-main">
       {activeImg && <img src={imageUrl(activeImg)} alt={listing.title} />}
      </div>
      {listing.images.length > 1 && (
       <div className="gallery-thumbs">
        {listing.images.map((img) => (
         <div
          key={img.id}
          className={`gallery-thumb ${activeImg === img.image ? "active" : ""}`}
          onClick={() => setActiveImg(img.image)}
         >
          <img src={imageUrl(img.image)} alt="" />
         </div>
        ))}
       </div>
      )}
     </div>

     <h1 className="section-title" style={{ marginTop: "1.5rem" }}>{listing.title}</h1>
     <div className="card-meta mb-4">{listing.county} {listing.location_detail && `· ${listing.location_detail}`}</div>

     <div className="flex gap-2 mb-4" style={{ flexWrap: "wrap" }}>
      <span className="badge badge-green">{listing.quality_grade.replace("_", " ")}</span>
      {listing.is_organic && <span className="badge badge-green">Organic</span>}
      <span className="badge badge-gray">{listing.quantity_available} {listing.unit.toLowerCase()} available</span>
     </div>

     {listing.description && (
      <p style={{ color: "var(--gray-700)", lineHeight: 1.7 }}>{listing.description}</p>
     )}
    </div>

    <aside className="sticky-side">
     <div className="card" style={{ padding: "1.5rem" }}>
      <div className="card-price" style={{ fontSize: "1.8rem", marginTop: 0 }}>
       KES {Number(listing.price_per_unit).toLocaleString()}
       <span> / {listing.unit.toLowerCase()}</span>
      </div>
      <div className="text-sm muted mt-2 mb-4">Available from {listing.county}</div>

      {sent ? (
       <div className="badge badge-green" style={{ padding: ".75rem 1rem", display: "block", textAlign: "center" }}>
        Inquiry sent!
       </div>
      ) : (
       <button
        className="btn btn-primary btn-block"
        onClick={() => {
         if (!user) { window.location.href = "/login"; return; }
         if (user.role !== "BUYER") { alert("Only buyers can send inquiries."); return; }
         setShowForm(true);
        }}
       >
        Message farmer
       </button>
      )}

      {user?.role === "BUYER" && (
       <button
        className={`btn ${isSaved ? "btn-secondary" : "btn-outline"} btn-block mt-2`}
        onClick={toggleSave}
       >
        {isSaved ? "Saved" : "Save for later"}
       </button>
      )}

      {farmer.whatsapp && (
       <a
        href={`https://wa.me/${farmer.whatsapp.replace(/\D/g, "")}`}
        target="_blank" rel="noreferrer"
        className="btn btn-outline btn-block mt-2"
       >
        WhatsApp
       </a>
      )}
     </div>

     <div className="card" style={{ padding: "1.5rem", textAlign: "center" }}>
      <div style={{ fontSize: "2.5rem" }}></div>
      <div className="font-bold">{farmer.farm_name || farmer.username}</div>
      <div className="text-sm muted mt-2">{farmer.county}</div>
      <Link to={`/farmers/${farmer.id}`} className="btn btn-outline btn-sm mt-4" style={{ width: "100%" }}>
       View farm profile
      </Link>
     </div>
    </aside>
   </div>

   {showForm && (
    <div
     style={{ position: "fixed", inset: 0, background: "rgba(0,0,0,.5)", zIndex: 100, display: "grid", placeItems: "center", padding: "1rem" }}
     onClick={() => setShowForm(false)}
    >
     <form
      className="auth-wrap"
      style={{ margin: 0, width: "100%" }}
      onClick={(e) => e.stopPropagation()}
      onSubmit={sendInquiry}
     >
      <h2>Contact {farmer.farm_name || farmer.username}</h2>
      <p className="sub">Tell them what you need</p>
      <div className="form-group">
       <label>Quantity needed ({listing.unit.toLowerCase()})</label>
       <input value={quantity} onChange={(e) => setQuantity(e.target.value)} placeholder="e.g. 50" />
      </div>
      <div className="form-group">
       <label>Message</label>
       <textarea
        value={message} onChange={(e) => setMessage(e.target.value)}
        rows={4} placeholder="Hi, I'd like to order…" required
       />
      </div>
      <div className="flex gap-2">
       <button type="button" className="btn btn-secondary" style={{ flex: 1 }} onClick={() => setShowForm(false)}>Cancel</button>
       <button type="submit" className="btn btn-primary" style={{ flex: 1 }} disabled={sending}>
        {sending ? "Sending…" : "Send inquiry"}
       </button>
      </div>
     </form>
    </div>
   )}
  </div>
 );
}
