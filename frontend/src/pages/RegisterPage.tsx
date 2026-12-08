import { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { useAuth } from "../context/AuthContext";

const COUNTIES = [
 "Nairobi",
 "Kiambu",
 "Nakuru",
 "Nyeri",
 "Meru",
 "Muranga",
 "Nyandarua",
 "Kisumu",
 "Kajiado",
 "Uasin Gishu",
 "Mombasa",
 "Kisii",
 "Machakos",
 "Kitui",
 "Bungoma",
 "Kakamega",
 "Embu",
 "Kericho",
 "Narok",
 "Nandi",
];

export default function RegisterPage() {
 const [form, setForm] = useState({
  username: "",
  email: "",
  password: "",
  phone_number: "",
  county: "",
  role: "BUYER",
 });
 const [error, setError] = useState("");
 const [loading, setLoading] = useState(false);
 const { register } = useAuth();
 const navigate = useNavigate();

 const submit = async (e: React.FormEvent) => {
  e.preventDefault();
  setError("");
  setLoading(true);
  try {
   await register({
    username: form.username.trim(),
    email: form.email.trim(),
    password: form.password,
    phone_number: form.phone_number.trim(),
    county: form.county,
    role: form.role,
   });
   navigate("/dashboard");
  } catch (err: any) {
   const data = err?.response?.data;
   if (typeof data === "string") setError(data);
   else if (typeof data === "object" && data !== null)
    setError(JSON.stringify(data, null, 2));
   else setError("Registration failed.");
  } finally {
   setLoading(false);
  }
 };

 return (
  <div className="page">
   <form className="auth-wrap" onSubmit={submit} style={{ maxWidth: 520 }}>
    <h2>Join ShambaLink </h2>
    <p className="sub">Free account. Buy or sell directly.</p>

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
       whiteSpace: "pre-wrap",
      }}
     >
      {error}
     </div>
    )}

    <div className="form-group">
     <label>I want to</label>
     <div className="chips" style={{ margin: 0 }}>
      {[
       { v: "FARMER", label: "Sell produce" },
       { v: "BUYER", label: "Buy produce" },
       { v: "AGGREGATOR", label: "Aggregate" },
      ].map((r) => (
       <button
        key={r.v}
        type="button"
        className={`chip ${form.role === r.v ? "active" : ""}`}
        onClick={() => setForm({ ...form, role: r.v })}
       >
        {r.label}
       </button>
      ))}
     </div>
    </div>

    <div className="form-group">
     <label>Username</label>
     <input
      required
      value={form.username}
      onChange={(e) => setForm({ ...form, username: e.target.value })}
      placeholder="e.g. jane_doe"
     />
    </div>

    <div className="form-group">
     <label>Email</label>
     <input
      type="email"
      required
      value={form.email}
      onChange={(e) => setForm({ ...form, email: e.target.value })}
      placeholder="you@example.com"
     />
    </div>

    <div className="form-group">
     <label>Phone number</label>
     <input
      value={form.phone_number}
      onChange={(e) => setForm({ ...form, phone_number: e.target.value })}
      placeholder="07XX XXX XXX"
     />
    </div>

    <div className="form-group">
     <label>County</label>
     <select
      required
      value={form.county}
      onChange={(e) => setForm({ ...form, county: e.target.value })}
     >
      <option value="">Choose a county</option>
      {COUNTIES.map((c) => (
       <option key={c} value={c}>
        {c}
       </option>
      ))}
     </select>
    </div>

    <div className="form-group">
     <label>Password</label>
     <input
      type="password"
      required
      minLength={6}
      value={form.password}
      onChange={(e) => setForm({ ...form, password: e.target.value })}
      placeholder="At least 6 characters"
     />
    </div>

    <button
     type="submit"
     className="btn btn-primary btn-block"
     disabled={loading}
    >
     {loading ? "Creating account…" : "Create account"}
    </button>

    <p
     className="text-sm muted"
     style={{ textAlign: "center", marginTop: "1.25rem" }}
    >
     Already have an account?{" "}
     <Link
      to="/login"
      style={{ color: "var(--green-700)", fontWeight: 600 }}
     >
      Sign in
     </Link>
    </p>
   </form>
  </div>
 );
}
