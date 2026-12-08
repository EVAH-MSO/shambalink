import { Link, useNavigate } from "react-router-dom";
import { useAuth } from "../context/AuthContext";

export function DashboardPage() {
 const { user, logout } = useAuth();
 const navigate = useNavigate();

 if (!user) return null;

 const isFarmer = user.role === "FARMER";
 const isBuyer = user.role === "BUYER";

 return (
  <div className="page container" style={{ maxWidth: 800 }}>
   {/* Profile header */}
   <div className="card" style={{ padding: "2rem", marginBottom: "1.5rem", display: "flex", gap: "1.5rem", alignItems: "center", flexWrap: "wrap" }}>
    <div style={{ width: 80, height: 80, borderRadius: "50%", background: "var(--green-100)", display: "grid", placeItems: "center", fontSize: "2rem", flexShrink: 0 }}>
     {isFarmer ? "" : isBuyer ? "" : ""}
    </div>
    <div style={{ flex: 1, minWidth: 200 }}>
     <h1 style={{ fontSize: "1.5rem", fontWeight: 800, marginBottom: ".25rem" }}>{user.username}</h1>
     <div className="text-sm muted">{user.county || "No county"} · {user.role}</div>
    </div>
    <button className="btn btn-outline btn-sm" onClick={() => { logout(); navigate("/"); }}>Sign out</button>
   </div>

   {/* Contact */}
   <div className="card" style={{ padding: "1.5rem", marginBottom: "1.5rem" }}>
    <h2 style={{ fontSize: "1.05rem", fontWeight: 700, marginBottom: "1rem" }}>Account information</h2>
    <div className="text-sm mb-2"><strong>Email:</strong> {user.email}</div>
    <div className="text-sm mb-2"><strong>Phone:</strong> {user.phone_number || "Not set"}</div>
    <div className="text-sm"><strong>County:</strong> {user.county || "Not set"}</div>
   </div>

   {/* Quick actions */}
   <h2 style={{ fontSize: "1.05rem", fontWeight: 700, marginBottom: "1rem" }}>Quick actions</h2>
   <div className="grid" style={{ gridTemplateColumns: "repeat(auto-fit, minmax(220px, 1fr))" }}>
    {isFarmer && (
     <>
      <ActionCard to="/farmer" icon="" title="My Farm" desc="Listings, inquiries, stats" />
      <ActionCard to="/market" icon="" title="Browse Market" desc="See what others sell" />
      <ActionCard to="/farmers" icon="" title="Other Farmers" desc="Connect with growers" />
     </>
    )}
    {isBuyer && (
     <>
      <ActionCard to="/buyer" icon="" title="My Inquiries" desc="Messages to farmers" />
      <ActionCard to="/market" icon="" title="Browse Market" desc="Find fresh produce" />
      <ActionCard to="/farmers" icon="" title="Meet Farmers" desc="Contact growers directly" />
     </>
    )}
    {!isFarmer && !isBuyer && (
     <>
      <ActionCard to="/market" icon="" title="Browse Market" desc="Find fresh produce" />
      <ActionCard to="/farmers" icon="" title="Meet Farmers" desc="Contact growers" />
     </>
    )}
   </div>
  </div>
 );
}

function ActionCard({ to, icon, title, desc }: { to: string; icon: string; title: string; desc: string }) {
 return (
  <Link to={to} className="card" style={{ padding: "1.25rem", display: "block" }}>
   <div style={{ fontSize: "1.75rem", marginBottom: ".5rem" }}>{icon}</div>
   <div className="font-bold">{title}</div>
   <div className="text-sm muted mt-2">{desc}</div>
  </Link>
 );
}
