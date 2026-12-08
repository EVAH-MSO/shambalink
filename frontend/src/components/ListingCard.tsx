import { Link } from "react-router-dom";
import type { Listing } from "../types/listing";
import { imageUrl } from "../api/listings";

export default function ListingCard({ listing }: { listing: Listing }) {
 return (
  <Link to={`/listings/${listing.id}`} className="card">
   <div className="card-img">
    {listing.cover_image ? (
     <img src={imageUrl(listing.cover_image)} alt={listing.title} loading="lazy" />
    ) : (
     <div style={{ display: "grid", placeItems: "center", height: "100%", color: "#94a3b8" }}>
      No image
     </div>
    )}
    {listing.is_organic && (
     <span className="badge badge-green" style={{ position: "absolute", top: 10, left: 10 }}>
      Organic
     </span>
    )}
   </div>
   <div className="card-body">
    <div className="card-title">{listing.title}</div>
    <div className="card-meta">{listing.county}</div>
    <div className="card-meta">{listing.farmer.farm_name || listing.farmer.username}</div>
    <div className="card-price">
     KES {Number(listing.price_per_unit).toLocaleString()}
     <span> / {listing.unit.toLowerCase()}</span>
    </div>
   </div>
  </Link>
 );
}
