import { useEffect, useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { fetchCategories, fetchFarmers, fetchListings } from "../api/listings";
import type { Category, FarmerInfo, Listing } from "../types/listing";
import ListingCard from "../components/ListingCard";
import FarmerCard from "../components/FarmerCard";

export default function HomePage() {
 const [listings, setListings] = useState<Listing[]>([]);
 const [categories, setCategories] = useState<Category[]>([]);
 const [farmers, setFarmers] = useState<FarmerInfo[]>([]);
 const [q, setQ] = useState("");
 const navigate = useNavigate();

 useEffect(() => {
  fetchListings().then(setListings).catch(console.error);
  fetchCategories().then(setCategories).catch(console.error);
  fetchFarmers().then((f) => setFarmers(f.slice(0, 4))).catch(console.error);
 }, []);

 return (
  <div className="page">
   <section className="hero">
    <h1>Fresh produce, straight from the farm</h1>
    <p>Connect directly with Kenyan farmers. Search, browse, and contact — no middlemen.</p>
    <form
     className="hero-search"
     onSubmit={(e) => {
      e.preventDefault();
      navigate(`/market?search=${encodeURIComponent(q.trim())}`);
     }}
    >
     <input
      value={q}
      onChange={(e) => setQ(e.target.value)}
      placeholder="Try 'tomatoes', 'maize', or 'Kajiado'"
     />
     <button className="btn btn-primary" type="submit">Search</button>
    </form>
   </section>

   <div className="container">
    <div className="chips">
     {categories.map((c) => (
      <Link key={c.id} to={`/market?category=${c.slug}`} className="chip">
       {c.name}
      </Link>
     ))}
    </div>

    <h2 className="section-title">Featured listings</h2>
    <p className="section-sub">Fresh from farms across Kenya</p>
    <div className="grid">
     {listings.slice(0, 8).map((l) => <ListingCard key={l.id} listing={l} />)}
    </div>
    <div className="mt-4" style={{ textAlign: "center" }}>
     <Link to="/market" className="btn btn-outline">Browse all listings </Link>
    </div>

    {farmers.length > 0 && (
     <>
      <h2 className="section-title" style={{ marginTop: "3rem" }}>Meet the farmers</h2>
      <p className="section-sub">Real people, real produce</p>
      <div className="grid">
       {farmers.map((f) => <FarmerCard key={f.id} farmer={f} />)}
      </div>
     </>
    )}
   </div>
  </div>
 );
}
