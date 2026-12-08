import api from "./client";
import type { Category, CreateListingPayload, FarmerInfo, Listing } from "../types/listing";

export const API_ORIGIN = "http://127.0.0.1:8000";

export const imageUrl = (url: string | null | undefined) => {
 if (!url) return "";
 return url.startsWith("http") ? url : `${API_ORIGIN}${url}`;
};

export const fetchCategories = async (): Promise<Category[]> => {
 const { data } = await api.get<Category[]>("/categories/");
 return data;
};

export const fetchListings = async (params: Record<string, string> = {}): Promise<Listing[]> => {
 const { data } = await api.get<Listing[]>("/listings/", { params });
 return data;
};

export const fetchListing = async (id: number | string): Promise<Listing> => {
 const { data } = await api.get<Listing>(`/listings/${id}/`);
 return data;
};

export const fetchMyListings = async (): Promise<Listing[]> => {
 const { data } = await api.get<Listing[]>("/listings/mine/");
 return data;
};

export const createListing = async (payload: CreateListingPayload): Promise<Listing> => {
 const { data } = await api.post<Listing>("/listings/", payload);
 return data;
};

export const updateListing = async (
 id: number,
 payload: Partial<CreateListingPayload> & { status?: "ACTIVE" | "PAUSED" | "SOLD_OUT" },
): Promise<Listing> => {
 const { data } = await api.patch<Listing>(`/listings/${id}/`, payload);
 return data;
};

export const deleteListing = async (id: number): Promise<void> => {
 await api.delete(`/listings/${id}/`);
};

export const uploadListingImage = async (listingId: number, file: File) => {
 const form = new FormData();
 form.append("image", file);
 const { data } = await api.post(`/listings/${listingId}/images/`, form);
 return data;
};

export const fetchFarmers = async (): Promise<FarmerInfo[]> => {
 const { data } = await api.get<FarmerInfo[]>("/farmers/");
 return data;
};

export const fetchFarmer = async (id: number | string): Promise<FarmerInfo> => {
 const { data } = await api.get<FarmerInfo>(`/farmers/${id}/`);
 return data;
};
