import {
 createContext,
 useContext,
 useEffect,
 useState,
 type ReactNode,
} from "react";
import api from "../api/client";

export interface User {
 id: number;
 username: string;
 email: string;
 role: "FARMER" | "BUYER" | "AGGREGATOR" | "ADMIN";
 phone_number: string;
 county: string;
}

interface AuthContextType {
 user: User | null;
 isLoading: boolean;
 login: (username: string, password: string) => Promise<void>;
 register: (payload: RegisterPayload) => Promise<void>;
 logout: () => void;
}

export interface RegisterPayload {
 username: string;
 email: string;
 password: string;
 phone_number?: string;
 county?: string;
 role?: string;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export function AuthProvider({ children }: { children: ReactNode }) {
 const [user, setUser] = useState<User | null>(null);
 const [isLoading, setIsLoading] = useState(true);

 useEffect(() => {
  const token = localStorage.getItem("access");
  if (!token) {
   setIsLoading(false);
   return;
  }
  api
   .get<User>("/auth/me/")
   .then((res) => setUser(res.data))
   .catch(() => {
    localStorage.removeItem("access");
    localStorage.removeItem("refresh");
   })
   .finally(() => setIsLoading(false));
 }, []);

 const login = async (username: string, password: string) => {
  // SimpleJWT expects exactly these two keys
  const { data } = await api.post("/auth/login/", { username, password });
  localStorage.setItem("access", data.access);
  localStorage.setItem("refresh", data.refresh);
  const me = await api.get<User>("/auth/me/");
  setUser(me.data);
 };

 const register = async (payload: RegisterPayload) => {
  await api.post("/auth/register/", payload);
  await login(payload.username, payload.password);
 };

 const logout = () => {
  localStorage.removeItem("access");
  localStorage.removeItem("refresh");
  setUser(null);
 };

 return (
  <AuthContext.Provider value={{ user, isLoading, login, register, logout }}>
   {children}
  </AuthContext.Provider>
 );
}

export function useAuth() {
 const ctx = useContext(AuthContext);
 if (!ctx) throw new Error("useAuth must be used inside AuthProvider");
 return ctx;
}
