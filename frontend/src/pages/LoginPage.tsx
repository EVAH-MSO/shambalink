import { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { useAuth } from "../context/AuthContext";

export default function LoginPage() {
 const [username, setUsername] = useState("");
 const [password, setPassword] = useState("");
 const [error, setError] = useState("");
 const [loading, setLoading] = useState(false);
 const { login } = useAuth();
 const navigate = useNavigate();

 const submit = async (e: React.FormEvent) => {
  e.preventDefault();
  setError("");
  setLoading(true);
  try {
   await login(username.trim(), password);
   navigate("/dashboard");
  } catch (err: any) {
   const d = err?.response?.data;
   if (d?.detail) setError(d.detail);
   else if (typeof d === "object" && d !== null) setError(JSON.stringify(d));
   else setError("Invalid username or password.");
  } finally {
   setLoading(false);
  }
 };

 return (
  <div className="page">
   <form className="auth-wrap" onSubmit={submit}>
    <h2>Welcome back </h2>
    <p className="sub">Sign in to your ShambaLink account</p>

    {error && (
     <div
      style={{
       background: "#fef2f2",
       color: "#b91c1c",
       padding: ".75rem 1rem",
       borderRadius: 8,
       marginBottom: "1rem",
       fontSize: ".9rem",
       wordBreak: "break-word",
      }}
     >
      {error}
     </div>
    )}

    <div className="form-group">
     <label>Username</label>
     <input
      required
      autoFocus
      value={username}
      onChange={(e) => setUsername(e.target.value)}
      placeholder="e.g. john_mwangi"
     />
    </div>

    <div className="form-group">
     <label>Password</label>
     <input
      type="password"
      required
      value={password}
      onChange={(e) => setPassword(e.target.value)}
      placeholder="••••••••"
     />
    </div>

    <button
     type="submit"
     className="btn btn-primary btn-block"
     disabled={loading}
    >
     {loading ? "Signing in…" : "Sign in"}
    </button>

    <p
     className="text-sm muted"
     style={{ textAlign: "center", marginTop: "1.25rem" }}
    >
     No account?{" "}
     <Link
      to="/register"
      style={{ color: "var(--green-700)", fontWeight: 600 }}
     >
      Sign up free
     </Link>
    </p>
   </form>
  </div>
 );
}
