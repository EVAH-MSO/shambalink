import { useEffect, useMemo, useState } from "react";
import { Navigate, Link } from "react-router-dom";
import { useAuth } from "../context/AuthContext";
import { fetchMyInquiries } from "../api/inquiries";
import { fetchSaved, unsaveListing, type SavedItem } from "../api/saved";
import type { Inquiry } from "../types/inquiry";
import ListingCard from "../components/ListingCard";

type Tab = "overview" | "inquiries" | "saved";

export default function BuyerDashboard() {
 const { user } = useAuth();
 const [tab, setTab] = useState<Tab>("overview");
 const [inquiries, setInquiries] = useState<Inquiry[]>([]);
 const [saved, setSaved] = useState<SavedItem[]>([]);
 const [filter, setFilter] = useState<"ALL" | "NEW" | "REPLIED" | "CLOSED">("ALL");

 useEffect(() => {
  if (user?.role !== "BUYER") return;
  fetchMyInquiries().then(setInquiries).catch(console.error);
  fetchSaved().then(setSaved).catch(console.error);
 }, [user]);

 if (!user) return <Navigate to="/login" replace />;
 if (user.role !== "BUYER") return <Navigate to="/dashboard" replace />;

 const farmersContacted = useMemo(
  () => new Set(inquiries.map((q) => q.listing_detail.farmer.id)).size,
  [inquiries],
 );

 const filtered =
  filter === "ALL" ? inquiries : inquiries.filter((q) => q.status === filter);

 return (
  <div className="page container">
   <h1 className="section-title">Welcome, {user.username} </h1>
   <p className="section-sub">Your buying activity on ShambaLink</p>

   <div className="chips">
    <button className={`chip ${tab === "overview" ? "active" : ""}`} onClick={() => setTab("overview")}>Overview</button>
    <button className={`chip ${tab === "inquiries" ? "active" : ""}`} onClick={() => setTab("inquiries")}>Inquiries ({inquiries.length})</button>
    <button className={`chip ${tab === "saved" ? "active" : ""}`} onClick={() => setTab("saved")}>Saved ({saved.length})</button>
    <Link to="/market" className="chip">Browse marketplace </Link>
   </div>

   {tab === "overview" && (
    <>
     <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))", gap: "1rem", marginBottom: "2rem" }}>
      <Stat label="Inquiries sent" value={inquiries.length} icon="" />
      <Stat label="Farmers contacted" value={farmersContacted} icon="" />
      <Stat label="Saved listings" value={saved.length} icon="" />
     </div>

     <h2 className="section-title">Recent activity</h2>
     {inquiries.length === 0 ? (
      <div className="empty">
       <h3>No activity yet</h3>
       <p>Start by browsing the marketplace and messaging a farmer.</p>
       <Link to="/market" className="btn btn-primary mt-4">Browse now</Link>
      </div>
     ) : (
      inquiries.slice(0, 5).map((q) => <InquiryRow key={q.id} q={q} />)
     )}
    </>
   )}

   {tab === "inquiries" && (
    <>
     <div className="chips" style={{ marginBottom: "1rem" }}>
      {(["ALL", "NEW", "REPLIED", "CLOSED"] as const).map((f) => (
       <button key={f} className={`chip ${filter === f ? "active" : ""}`} onClick={() => setFilter(f)}>{f}</button>
      ))}
     </div>
     {filtered.length === 0 ? (
      <div className="empty"><h3>No {filter === "ALL" ? "" : filter.toLowerCase() + " "}inquiries</h3></div>
     ) : (
      filtered.map((q) => <InquiryRow key={q.id} q={q} />)
     )}
    </>
   )}

   {tab === "saved" && (
    saved.length === 0 ? (
     <div className="empty">
      <h3>Nothing saved yet</h3>
      <p>Tap the heart on any listing to keep it for later.</p>
      <Link to="/market" className="btn btn-primary mt-4">Browse marketplace</Link>
     </div>
    ) : (
     <div className="grid">
      {saved.map((item) => (
       <div key={item.id} style={{ position: "relative" }}>
        <ListingCard listing={item.listing_detail} />
        <button
         className="btn btn-danger btn-sm"
         style={{ position: "absolute", top: 10, right: 10, zIndex: 10 }}
         onClick={async () => {
          await unsaveListing(item.id);
          setSaved(saved.filter((s) => s.id !== item.id));
         }}
        ></button>
       </div>
      ))}
     </div>
    )
   )}
  </div>
 );
}

function Stat({ label, value, icon }: { label: string; value: number; icon: string }) {
 return (
  <div className="card" style={{ padding: "1.25rem" }}>
   <div style={{ fontSize: "1.75rem" }}>{icon}</div>
   <div style={{ fontSize: "2rem", fontWeight: 800, color: "var(--green-700)", marginTop: ".25rem" }}>{value}</div>
   <div className="text-sm muted">{label}</div>
  </div>
 );
}

function InquiryRow({ q }: { q: Inquiry }) {
 const f = q.listing_detail.farmer;
 const badge = q.status === "NEW" ? "badge-amber" : q.status === "REPLIED" ? "badge-green" : "badge-gray";
 return (
  <div className="inquiry-row">
   <div style={{ flex: 1 }}>
    <div className="font-bold">
     <Link to={`/listings/${q.listing}`}>{q.listing_detail.title}</Link>
     <span className={`badge ${badge}`} style={{ marginLeft: ".5rem" }}>{q.status}</span>
    </div>
    <div className="text-sm muted mt-2">To: {f.farm_name || f.username} · {f.county}</div>
    <div className="text-sm mt-2">{q.message}</div>
    {q.quantity_needed && (
     <div className="text-sm muted mt-2">
      Quantity: {q.quantity_needed} {q.listing_detail.unit.toLowerCase()}
     </div>
    )}
    <div className="text-xs muted mt-2">{new Date(q.created_at).toLocaleString()}</div>
   </div>
  </div>
 );
}
