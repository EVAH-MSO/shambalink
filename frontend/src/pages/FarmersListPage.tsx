import { useEffect, useState } from "react";
import { fetchFarmers } from "../api/listings";
import type { FarmerInfo } from "../types/listing";
import FarmerCard from "../components/FarmerCard";

export default function FarmersListPage() {
 const [farmers, setFarmers] = useState<FarmerInfo[]>([]);
 useEffect(() => { fetchFarmers().then(setFarmers).catch(console.error); }, []);
 return (
  <div className="page container">
   <h1 className="section-title">Farmers</h1>
   <p className="section-sub">Meet the growers on ShambaLink</p>
   <div className="grid">
    {farmers.map((f) => <FarmerCard key={f.id} farmer={f} />)}
   </div>
  </div>
 );
}
