import { Link } from "react-router-dom";
import type { FarmerInfo } from "../types/listing";
import { imageUrl } from "../api/listings";

export default function FarmerCard({ farmer }: { farmer: FarmerInfo }) {
 return (
  <div className="card" style={{ padding: "1.25rem", textAlign: "center" }}>
   <div
    style={{
     width: 80, height: 80, borderRadius: "50%", overflow: "hidden",
     margin: "0 auto .75rem", background: "#e5e7eb",
     display: "grid", placeItems: "center",
    }}
   >
    {farmer.profile_photo ? (
     <img
      src={imageUrl(farmer.profile_photo)}
      alt={farmer.username}
      style={{ width: "100%", height: "100%", objectFit: "cover" }}
     />
    ) : (
     <span style={{ fontSize: "2rem" }}></span>
    )}
   </div>
   <div className="font-bold">{farmer.farm_name || farmer.username}</div>
   <div className="text-sm muted mt-2">{farmer.county}</div>
   <Link to={`/farmers/${farmer.id}`} className="btn btn-outline btn-sm mt-4" style={{ width: "100%" }}>
    View Farm
   </Link>
  </div>
 );
}
