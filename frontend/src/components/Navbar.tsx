import { Link, useNavigate } from "react-router-dom";
import { useAuth } from "../context/AuthContext";

export default function Navbar() {
 const { user, logout } = useAuth();
 const navigate = useNavigate();

 const handleLogout = () => {
  logout();
  navigate("/");
 };

 return (
  <nav className="nav">
   <div className="nav-inner">
    <Link to="/" className="nav-logo">ShambaLink</Link>
    <div className="nav-links">
     <Link to="/market">Market</Link>
     <Link to="/farmers">Farmers</Link>
     {user?.role === "FARMER" && <Link to="/farmer">My Farm</Link>}
     {user?.role === "BUYER" && <Link to="/buyer">Inquiries</Link>}
    </div>
    <div className="nav-actions">
     {user ? (
      <>
       <span className="text-sm muted" style={{ marginRight: ".5rem" }}>
        Hi, <strong>{user.username}</strong>
       </span>
       <button className="btn btn-ghost btn-sm" onClick={handleLogout}>Sign out</button>
      </>
     ) : (
      <>
       <Link to="/login" className="btn btn-ghost btn-sm">Log in</Link>
       <Link to="/register" className="btn btn-primary btn-sm">Sign up</Link>
      </>
     )}
    </div>
   </div>
  </nav>
 );
}
