import api from "./client";
import type { Listing } from "../types/listing";

export interface SavedItem {
 id: number;
 listing: number;
 listing_detail: Listing;
 created_at: string;
}

export const fetchSaved = async (): Promise<SavedItem[]> => {
 const { data } = await api.get<SavedItem[]>("/saved/");
 return data;
};

export const saveListing = async (listingId: number): Promise<void> => {
 await api.post("/saved/", { listing: listingId });
};

export const unsaveListing = async (savedId: number): Promise<void> => {
 await api.delete(`/saved/${savedId}/`);
};
