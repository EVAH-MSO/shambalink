import { useState } from "react";

export default function SearchBar({
 value,
 onSearch,
 placeholder = "Search produce...",
}: {
 value: string;
 onSearch: (q: string) => void;
 placeholder?: string;
}) {
 const [q, setQ] = useState(value);
 return (
  <form
   onSubmit={(e) => {
    e.preventDefault();
    onSearch(q.trim());
   }}
   style={{ display: "flex", gap: ".5rem", width: "100%" }}
  >
   <input
    value={q}
    onChange={(e) => setQ(e.target.value)}
    placeholder={placeholder}
   />
   <button className="btn btn-primary" type="submit">Search</button>
  </form>
 );
}
