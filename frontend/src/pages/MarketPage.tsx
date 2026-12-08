import { useEffect, useState } from "react";
import { useSearchParams } from "react-router-dom";
import { fetchCategories, fetchListings } from "../api/listings";
import type { Category, Listing } from "../types/listing";
import ListingCard from "../components/ListingCard";
import SearchBar from "../components/SearchBar";

export default function MarketPage() {
 const [params, setParams] = useSearchParams();
 const [listings, setListings] = useState<Listing[]>([]);
 const [categories, setCategories] = useState<Category[]>([]);
 const [loading, setLoading] = useState(false);

 const search = params.get("search") || "";
 const category = params.get("category") || "";
 const county = params.get("county") || "";

 useEffect(() => {
  fetchCategories().then(setCategories).catch(console.error);
 }, []);

 useEffect(() => {
  setLoading(true);
  const query: Record<string, string> = {};
  for (const [k, v] of params.entries()) if (v) query[k] = v;
  fetchListings(query)
   .then(setListings)
   .finally(() => setLoading(false));
 }, [params]);

 const setFilter = (key: string, value: string) => {
  const next = new URLSearchParams(params);
  if (value) next.set(key, value);
  else next.delete(key);
  setParams(next);
 };

 return (
  <div className="page container">
   <h1 className="section-title">Marketplace</h1>
   <p className="section-sub">Find fresh produce from verified farmers</p>

   <div className="mb-4">
    <SearchBar value={search} onSearch={(q) => setFilter("search", q)} />
   </div>

   <div className="market-layout">
    <aside className="filters">
     <h3>Category</h3>
     <select value={category} onChange={(e) => setFilter("category", e.target.value)}>
      <option value="">All categories</option>
      {categories.map((c) => (
       <option key={c.id} value={c.slug}>{c.name}</option>
      ))}
     </select>

     <h3>County</h3>
     <input
      value={county}
      onChange={(e) => setFilter("county", e.target.value)}
      placeholder="e.g. Kiambu"
     />

     <h3>Grade</h3>
     <select value={params.get("grade") || ""} onChange={(e) => setFilter("grade", e.target.value)}>
      <option value="">Any grade</option>
      <option value="GRADE_1">Grade 1</option>
      <option value="GRADE_2">Grade 2</option>
      <option value="STANDARD">Standard</option>
     </select>

     <button
      className="btn btn-secondary btn-sm"
      onClick={() => setParams(new URLSearchParams())}
     >
      Clear filters
     </button>
    </aside>

    <main>
     {loading ? (
      <div className="empty"><h3>Loading…</h3></div>
     ) : listings.length === 0 ? (
      <div className="empty">
       <h3>No listings found</h3>
       <p>Try a different search or clear the filters.</p>
      </div>
     ) : (
      <>
       <p className="muted text-sm mb-4">{listings.length} listing{listings.length === 1 ? "" : "s"}</p>
       <div className="grid">
        {listings.map((l) => <ListingCard key={l.id} listing={l} />)}
       </div>
      </>
     )}
    </main>
   </div>
  </div>
 );
}
