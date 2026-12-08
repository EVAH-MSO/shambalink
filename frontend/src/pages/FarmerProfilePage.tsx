import { useEffect, useState } from "react";
import { useParams } from "react-router-dom";
import { fetchFarmer, fetchListings, imageUrl } from "../api/listings";
import type { FarmerInfo, Listing } from "../types/listing";
import ListingCard from "../components/ListingCard";

export default function FarmerProfilePage() {
 const { id } = useParams();
 const [farmer, setFarmer] = useState<FarmerInfo | null>(null);
 const [listings, setListings] = useState<Listing[]>([]);

 useEffect(() => {
  if (!id) return;
  fetchFarmer(id).then(setFarmer).catch(console.error);
  fetchListings().then((all) => setListings(all.filter((l) => l.farmer.id === Number(id)))).catch(console.error);
 }, [id]);

 if (!farmer) return <div className="container"><div className="empty">Loading…</div></div>;

 return (
  <div className="page container">
   <div className="card" style={{ padding: "2rem", textAlign: "center", marginBottom: "2rem" }}>
    <div style={{ width: 100, height: 100, borderRadius: "50%", overflow: "hidden", margin: "0 auto 1rem", background: "#e5e7eb", display: "grid", placeItems: "center" }}>
     {farmer.profile_photo ? (
      <img src={imageUrl(farmer.profile_photo)} alt={farmer.username} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
     ) : <span style={{ fontSize: "3rem" }}></span>}
    </div>
    <h1 style={{ fontSize: "1.75rem", fontWeight: 800 }}>{farmer.farm_name || farmer.username}</h1>
    <div className="text-sm muted mt-2">{farmer.county}</div>
    {farmer.whatsapp && (
     <a href={`https://wa.me/${farmer.whatsapp.replace(/\D/g, "")}`} target="_blank" rel="noreferrer"
       className="btn btn-primary btn-sm mt-4">
      Contact on WhatsApp
     </a>
    )}
   </div>

   <h2 className="section-title">Active listings</h2>
   {listings.length === 0 ? (
    <div className="empty"><h3>No active listings</h3></div>
   ) : (
    <div className="grid">
     {listings.map((l) => <ListingCard key={l.id} listing={l} />)}
    </div>
   )}
  </div>
 );
}
