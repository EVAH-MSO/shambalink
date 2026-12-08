import { useEffect, useState } from "react";
import { Navigate } from "react-router-dom";
import { useAuth } from "../context/AuthContext";
import {
 createListing,
 deleteListing,
 fetchCategories,
 fetchMyListings,
 imageUrl,
 updateListing,
 uploadListingImage,
} from "../api/listings";
import { fetchReceivedInquiries, updateInquiry } from "../api/inquiries";
import type { Category, CreateListingPayload, Listing } from "../types/listing";
import type { Inquiry } from "../types/inquiry";

type Tab = "overview" | "listings" | "new" | "inquiries";

export default function FarmerDashboard() {
 const { user } = useAuth();
 const [tab, setTab] = useState<Tab>("overview");
 const [listings, setListings] = useState<Listing[]>([]);
 const [categories, setCategories] = useState<Category[]>([]);
 const [inquiries, setInquiries] = useState<Inquiry[]>([]);
 const [editing, setEditing] = useState<Listing | null>(null);
 const [filter, setFilter] = useState<"ALL" | "NEW" | "REPLIED" | "CLOSED">("ALL");

 useEffect(() => {
  if (user?.role !== "FARMER") return;
  fetchMyListings().then(setListings).catch(console.error);
  fetchCategories().then(setCategories).catch(console.error);
  fetchReceivedInquiries().then(setInquiries).catch(console.error);
 }, [user]);

 if (!user) return <Navigate to="/login" replace />;
 if (user.role !== "FARMER") return <Navigate to="/dashboard" replace />;

 const activeListings = listings.filter((l) => l.status === "ACTIVE");
 const newInquiries = inquiries.filter((q) => q.status === "NEW").length;
 const totalQty = activeListings.reduce((s, l) => s + Number(l.quantity_available), 0);
 const filteredInquiries =
  filter === "ALL" ? inquiries : inquiries.filter((q) => q.status === filter);

 const onDelete = async (id: number) => {
  if (!confirm("Delete this listing? This cannot be undone.")) return;
  try {
   await deleteListing(id);
   setListings((prev) => prev.filter((l) => l.id !== id));
  } catch {
   alert("Could not delete listing.");
  }
 };

 const onToggleStatus = async (l: Listing) => {
  const next = l.status === "PAUSED" ? "ACTIVE" : "PAUSED";
  try {
   const updated = await updateListing(l.id, { status: next });
   setListings((prev) => prev.map((x) => (x.id === l.id ? { ...x, status: updated.status } : x)));
  } catch {
   alert("Could not update status.");
  }
 };

 const onInquiryStatus = async (id: number, status: "NEW" | "REPLIED" | "CLOSED") => {
  try {
   await updateInquiry(id, { status });
   setInquiries((prev) => prev.map((q) => (q.id === id ? { ...q, status } : q)));
  } catch {
   alert("Could not update inquiry.");
  }
 };

 return (
  <div className="page container">
   <div className="flex between items-center mb-4" style={{ flexWrap: "wrap", gap: "1rem" }}>
    <div>
     <h1 className="section-title" style={{ marginBottom: ".25rem" }}>My Farm</h1>
     <p className="section-sub" style={{ marginBottom: 0 }}>Manage your produce and messages</p>
    </div>
    <button className="btn btn-primary" onClick={() => setTab("new")}>+ New listing</button>
   </div>

   <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(170px, 1fr))", gap: "1rem", marginBottom: "2rem" }}>
    <StatCard icon="" label="Active listings" value={activeListings.length} />
    <StatCard icon="" label="Total inquiries" value={inquiries.length} />
    <StatCard icon="" label="New inquiries" value={newInquiries} accent={newInquiries > 0} />
    <StatCard icon="" label="Total quantity listed" value={totalQty} />
   </div>

   <div className="chips" style={{ marginBottom: "1.5rem" }}>
    <button className={`chip ${tab === "overview" ? "active" : ""}`} onClick={() => setTab("overview")}>Overview</button>
    <button className={`chip ${tab === "listings" ? "active" : ""}`} onClick={() => setTab("listings")}>My Listings ({listings.length})</button>
    <button className={`chip ${tab === "inquiries" ? "active" : ""}`} onClick={() => setTab("inquiries")}>
     Inquiries{newInquiries > 0 ? ` (${newInquiries} new)` : ""}
    </button>
   </div>

   {tab === "overview" && (
    <OverviewTab
     listings={listings}
     inquiries={inquiries}
     onGoListings={() => setTab("listings")}
     onGoNew={() => setTab("new")}
    />
   )}

   {tab === "listings" && (
    listings.length === 0 ? (
     <EmptyState
      title="No listings yet"
      message="Create your first listing to start selling."
      actionLabel="+ Add listing"
      onAction={() => setTab("new")}
     />
    ) : (
     <div className="grid">
      {listings.map((l) => (
       <ListingManageCard
        key={l.id}
        listing={l}
        onEdit={() => setEditing(l)}
        onDelete={() => onDelete(l.id)}
        onToggle={() => onToggleStatus(l)}
       />
      ))}
     </div>
    )
   )}

   {tab === "new" && (
    <NewListingForm
     categories={categories}
     onCreated={(l) => {
      setListings([l, ...listings]);
      setTab("listings");
     }}
    />
   )}

   {tab === "inquiries" && (
    <>
     <div className="chips" style={{ marginBottom: "1rem" }}>
      {(["ALL", "NEW", "REPLIED", "CLOSED"] as const).map((f) => (
       <button key={f} className={`chip ${filter === f ? "active" : ""}`} onClick={() => setFilter(f)}>
        {f}
       </button>
      ))}
     </div>
     {filteredInquiries.length === 0 ? (
      <EmptyState
       title={`No ${filter === "ALL" ? "" : filter.toLowerCase() + " "}inquiries`}
       message="When buyers message you, they'll appear here."
       actionLabel="Browse marketplace"
       onAction={() => (window.location.href = "/market")}
      />
     ) : (
      filteredInquiries.map((q) => <InquiryCard key={q.id} inquiry={q} onStatus={onInquiryStatus} />)
     )}
    </>
   )}

   {editing && (
    <EditListingModal
     listing={editing}
     onClose={() => setEditing(null)}
     onSaved={(updated) => {
      setListings((prev) => prev.map((l) => (l.id === updated.id ? updated : l)));
      setEditing(null);
     }}
    />
   )}
  </div>
 );
}

function StatCard({ icon, label, value, accent }: { icon: string; label: string; value: number; accent?: boolean }) {
 return (
  <div className="card" style={{ padding: "1.25rem", borderColor: accent ? "#f59e0b" : undefined, borderWidth: accent ? 2 : 1 }}>
   <div style={{ fontSize: "1.75rem" }}>{icon}</div>
   <div style={{ fontSize: "1.75rem", fontWeight: 800, color: accent ? "#d97706" : "var(--green-700)", marginTop: ".25rem" }}>
    {value.toLocaleString()}
   </div>
   <div className="text-sm muted">{label}</div>
  </div>
 );
}

function EmptyState({ title, message, actionLabel, onAction }: { title: string; message: string; actionLabel: string; onAction: () => void }) {
 return (
  <div className="empty">
   <h3>{title}</h3>
   <p>{message}</p>
   <button className="btn btn-primary mt-4" onClick={onAction}>{actionLabel}</button>
  </div>
 );
}

function OverviewTab({ listings, inquiries, onGoListings, onGoNew }: { listings: Listing[]; inquiries: Inquiry[]; onGoListings: () => void; onGoNew: () => void }) {
 const recent = inquiries.slice(0, 3);
 const latestListings = listings.slice(0, 3);
 return (
  <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: "1.5rem" }}>
   <div>
    <h2 className="section-title" style={{ fontSize: "1.15rem" }}>Recent inquiries</h2>
    {recent.length === 0 ? (
     <div className="empty"><h3>No inquiries yet</h3><p>When buyers contact you, they'll show up here.</p></div>
    ) : (
     recent.map((q) => (
      <div key={q.id} className="inquiry-row">
       <div style={{ flex: 1 }}>
        <div className="font-bold text-sm">{q.buyer_username}</div>
        <div className="text-sm muted mt-2">{q.listing_detail.title}</div>
        <div className="text-sm mt-2">{q.message}</div>
       </div>
      </div>
     ))
    )}
   </div>
   <div>
    <h2 className="section-title" style={{ fontSize: "1.15rem" }}>Latest listings</h2>
    {latestListings.length === 0 ? (
     <div className="empty"><h3>No listings yet</h3><p>Post your first produce.</p></div>
    ) : (
     latestListings.map((l) => (
      <div key={l.id} className="inquiry-row">
       <div style={{ flex: 1 }}>
        <div className="font-bold text-sm">{l.title}</div>
        <div className="text-sm muted mt-2">KES {Number(l.price_per_unit).toLocaleString()} / {l.unit.toLowerCase()}</div>
        <div className="text-xs muted mt-2">{l.status}</div>
       </div>
      </div>
     ))
    )}
    <div className="flex" style={{ flexDirection: "column", gap: ".5rem", marginTop: "1rem" }}>
     <button className="btn btn-primary btn-block" onClick={onGoNew}>+ Post a new listing</button>
     <button className="btn btn-outline btn-block" onClick={onGoListings}>Manage my listings</button>
    </div>
   </div>
  </div>
 );
}

function ListingManageCard({ listing, onEdit, onDelete, onToggle }: { listing: Listing; onEdit: () => void; onDelete: () => void; onToggle: () => void }) {
 const badgeCls = listing.status === "ACTIVE" ? "badge-green" : listing.status === "PAUSED" ? "badge-amber" : "badge-gray";
 return (
  <div className="card">
   <div className="card-img">
    {listing.cover_image && <img src={imageUrl(listing.cover_image)} alt={listing.title} />}
    <span className={`badge ${badgeCls}`} style={{ position: "absolute", top: 10, left: 10 }}>{listing.status}</span>
   </div>
   <div className="card-body">
    <div className="card-title">{listing.title}</div>
    <div className="card-meta">KES {Number(listing.price_per_unit).toLocaleString()} / {listing.unit.toLowerCase()}</div>
    <div className="card-meta">{listing.quantity_available} {listing.unit.toLowerCase()} available</div>
    <div className="flex gap-2" style={{ marginTop: ".75rem" }}>
     <button className="btn btn-outline btn-sm" style={{ flex: 1 }} onClick={onEdit}>Edit</button>
     <button className="btn btn-secondary btn-sm" style={{ flex: 1 }} onClick={onToggle}>
      {listing.status === "PAUSED" ? "Resume" : "Pause"}
     </button>
     <button className="btn btn-danger btn-sm" onClick={onDelete}></button>
    </div>
   </div>
  </div>
 );
}

function InquiryCard({ inquiry: q, onStatus }: { inquiry: Inquiry; onStatus: (id: number, s: "NEW" | "REPLIED" | "CLOSED") => void }) {
 const f = q.listing_detail;
 const badge = q.status === "NEW" ? "badge-amber" : q.status === "REPLIED" ? "badge-green" : "badge-gray";
 return (
  <div className="inquiry-row">
   <div style={{ flex: 1 }}>
    <div className="font-bold">
     {q.buyer_username}
     <span className={`badge ${badge}`} style={{ marginLeft: ".5rem" }}>{q.status}</span>
    </div>
    <div className="text-sm muted mt-2">On: {f.title}</div>
    <div className="text-sm mt-2">{q.message}</div>
    {q.quantity_needed && (
     <div className="text-sm muted mt-2">Wants {q.quantity_needed} {f.unit.toLowerCase()}</div>
    )}
    {q.phone && (
     <a href={`tel:${q.phone}`} className="text-sm mt-2" style={{ color: "var(--green-700)", display: "inline-block" }}>{q.phone}</a>
    )}
    <div className="text-xs muted mt-2">{new Date(q.created_at).toLocaleString()}</div>
    <div className="flex gap-2" style={{ marginTop: ".75rem", flexWrap: "wrap" }}>
     {q.status !== "REPLIED" && (
      <button className="btn btn-primary btn-sm" onClick={() => onStatus(q.id, "REPLIED")}>Mark replied</button>
     )}
     {q.status !== "CLOSED" && (
      <button className="btn btn-secondary btn-sm" onClick={() => onStatus(q.id, "CLOSED")}>Close</button>
     )}
    </div>
   </div>
  </div>
 );
}

function NewListingForm({ categories, onCreated }: { categories: Category[]; onCreated: (l: Listing) => void }) {
 const [form, setForm] = useState<CreateListingPayload>({
  title: "", description: "", price_per_unit: "", unit: "KG",
  quantity_available: "", quality_grade: "GRADE_1", county: "",
  location_detail: "", is_organic: false, category_id: null,
 });
 const [files, setFiles] = useState<File[]>([]);
 const [saving, setSaving] = useState(false);

 const submit = async (e: React.FormEvent) => {
  e.preventDefault();
  setSaving(true);
  try {
   const created = await createListing(form);
   for (const f of files) await uploadListingImage(created.id, f);
   onCreated(created);
  } catch (err: any) {
   alert(err?.response?.data?.detail || "Could not save listing.");
  } finally {
   setSaving(false);
  }
 };

 return (
  <form onSubmit={submit} className="card" style={{ padding: "1.5rem", maxWidth: 700 }}>
   <h2 className="section-title" style={{ fontSize: "1.25rem", marginBottom: "1rem" }}>Create a new listing</h2>
   <div className="form-group">
    <label>Title *</label>
    <input required value={form.title} onChange={(e) => setForm({ ...form, title: e.target.value })} placeholder="e.g. Fresh Roma Tomatoes" />
   </div>
   <div className="form-group">
    <label>Category</label>
    <select value={form.category_id ?? ""} onChange={(e) => setForm({ ...form, category_id: e.target.value ? Number(e.target.value) : null })}>
     <option value="">Choose a category</option>
     {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
    </select>
   </div>
   <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: "1rem" }}>
    <div className="form-group">
     <label>Price (KES) *</label>
     <input required type="number" step="0.01" value={form.price_per_unit} onChange={(e) => setForm({ ...form, price_per_unit: e.target.value })} />
    </div>
    <div className="form-group">
     <label>Unit</label>
     <select value={form.unit} onChange={(e) => setForm({ ...form, unit: e.target.value as any })}>
      <option value="KG">kg</option><option value="BUNCH">bunch</option>
      <option value="BAG">bag</option><option value="CRATE">crate</option>
      <option value="PIECE">piece</option>
     </select>
    </div>
    <div className="form-group">
     <label>Quantity available *</label>
     <input required type="number" step="0.01" value={form.quantity_available} onChange={(e) => setForm({ ...form, quantity_available: e.target.value })} />
    </div>
    <div className="form-group">
     <label>Quality grade</label>
     <select value={form.quality_grade} onChange={(e) => setForm({ ...form, quality_grade: e.target.value as any })}>
      <option value="GRADE_1">Grade 1</option>
      <option value="GRADE_2">Grade 2</option>
      <option value="STANDARD">Standard</option>
     </select>
    </div>
    <div className="form-group">
     <label>County *</label>
     <input required value={form.county} onChange={(e) => setForm({ ...form, county: e.target.value })} />
    </div>
    <div className="form-group">
     <label>Location detail</label>
     <input value={form.location_detail} onChange={(e) => setForm({ ...form, location_detail: e.target.value })} placeholder="e.g. near Isinya" />
    </div>
   </div>
   <div className="form-group">
    <label>Description</label>
    <textarea rows={3} value={form.description} onChange={(e) => setForm({ ...form, description: e.target.value })} />
   </div>
   <div className="form-group" style={{ display: "flex", alignItems: "center", gap: ".5rem" }}>
    <input type="checkbox" style={{ width: "auto" }} checked={form.is_organic} onChange={(e) => setForm({ ...form, is_organic: e.target.checked })} />
    <label style={{ margin: 0 }}>Organic</label>
   </div>
   <div className="form-group">
    <label>Photos</label>
    <input type="file" accept="image/*" multiple onChange={(e) => setFiles(Array.from(e.target.files || []))} />
    {files.length > 0 && <div className="text-sm muted mt-2">{files.length} file(s) selected</div>}
   </div>
   <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? "Saving…" : "Publish listing"}</button>
  </form>
 );
}

function EditListingModal({ listing, onClose, onSaved }: { listing: Listing; onClose: () => void; onSaved: (l: Listing) => void }) {
 const [form, setForm] = useState({
  title: listing.title,
  description: listing.description,
  price_per_unit: listing.price_per_unit,
  quantity_available: listing.quantity_available,
  status: listing.status as "ACTIVE" | "PAUSED" | "SOLD_OUT",
  is_organic: listing.is_organic,
 });
 const [saving, setSaving] = useState(false);

 const save = async (e: React.FormEvent) => {
  e.preventDefault();
  setSaving(true);
  try {
   const updated = await updateListing(listing.id, form);
   onSaved(updated);
  } catch {
   alert("Could not save.");
  } finally {
   setSaving(false);
  }
 };

 return (
  <div
   style={{ position: "fixed", inset: 0, background: "rgba(0,0,0,.5)", zIndex: 100, display: "grid", placeItems: "center", padding: "1rem", overflowY: "auto" }}
   onClick={onClose}
  >
   <form
    className="auth-wrap"
    style={{ margin: 0, width: "100%", maxWidth: 560 }}
    onClick={(e) => e.stopPropagation()}
    onSubmit={save}
   >
    <h2>Edit listing</h2>
    <p className="sub">Update your listing details</p>
    <div className="form-group">
     <label>Title</label>
     <input value={form.title} onChange={(e) => setForm({ ...form, title: e.target.value })} />
    </div>
    <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: ".75rem" }}>
     <div className="form-group">
      <label>Price (KES)</label>
      <input type="number" step="0.01" value={form.price_per_unit} onChange={(e) => setForm({ ...form, price_per_unit: e.target.value })} />
     </div>
     <div className="form-group">
      <label>Quantity</label>
      <input type="number" step="0.01" value={form.quantity_available} onChange={(e) => setForm({ ...form, quantity_available: e.target.value })} />
     </div>
    </div>
    <div className="form-group">
     <label>Description</label>
     <textarea rows={3} value={form.description} onChange={(e) => setForm({ ...form, description: e.target.value })} />
    </div>
    <div className="form-group">
     <label>Status</label>
     <select value={form.status} onChange={(e) => setForm({ ...form, status: e.target.value as any })}>
      <option value="ACTIVE">Active</option>
      <option value="PAUSED">Paused</option>
      <option value="SOLD_OUT">Sold out</option>
     </select>
    </div>
    <div className="form-group" style={{ display: "flex", alignItems: "center", gap: ".5rem" }}>
     <input type="checkbox" style={{ width: "auto" }} checked={form.is_organic} onChange={(e) => setForm({ ...form, is_organic: e.target.checked })} />
     <label style={{ margin: 0 }}>Organic</label>
    </div>
    <div className="flex gap-2">
     <button type="button" className="btn btn-secondary" style={{ flex: 1 }} onClick={onClose}>Cancel</button>
     <button type="submit" className="btn btn-primary" style={{ flex: 1 }} disabled={saving}>{saving ? "Saving…" : "Save changes"}</button>
    </div>
   </form>
  </div>
 );
}
