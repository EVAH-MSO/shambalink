import "./styles.css";
import { type ReactNode } from "react";
import { BrowserRouter, Navigate, Route, Routes } from "react-router-dom";
import { AuthProvider, useAuth } from "./context/AuthContext";

import Navbar from "./components/Navbar";
import HomePage from "./pages/HomePage";
import MarketPage from "./pages/MarketPage";
import ListingDetailPage from "./pages/ListingDetailPage";
import FarmersListPage from "./pages/FarmersListPage";
import FarmerProfilePage from "./pages/FarmerProfilePage";
import FarmerDashboard from "./pages/FarmerDashboard";
import BuyerDashboard from "./pages/BuyerDashboard";
import { DashboardPage } from "./pages/DashboardPage";
import LoginPage from "./pages/LoginPage"; // default import
import RegisterPage from "./pages/RegisterPage"; // default import

function ProtectedRoute({ children }: { children: ReactNode }) {
 const { user, isLoading } = useAuth();

 if (isLoading) {
  return (
   <div
    className="container"
    style={{ textAlign: "center", padding: "3rem" }}
   >
    Loading...
   </div>
  );
 }

 if (!user) return <Navigate to="/login" replace />;

 return <>{children}</>;
}

export function App() {
 return (
  <AuthProvider>
   <BrowserRouter>
    <Navbar />
    <Routes>
     <Route path="/" element={<HomePage />} />
     <Route path="/market" element={<MarketPage />} />
     <Route path="/listings/:id" element={<ListingDetailPage />} />
     <Route path="/farmers" element={<FarmersListPage />} />
     <Route path="/farmers/:id" element={<FarmerProfilePage />} />
     <Route path="/login" element={<LoginPage />} />
     <Route path="/register" element={<RegisterPage />} />
     <Route
      path="/dashboard"
      element={
       <ProtectedRoute>
        <DashboardPage />
       </ProtectedRoute>
      }
     />
     <Route
      path="/farmer"
      element={
       <ProtectedRoute>
        <FarmerDashboard />
       </ProtectedRoute>
      }
     />
     <Route
      path="/buyer"
      element={
       <ProtectedRoute>
        <BuyerDashboard />
       </ProtectedRoute>
      }
     />
     <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
   </BrowserRouter>
  </AuthProvider>
 );
}

export default App;
