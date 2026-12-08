import api from "./client";
import type { CreateInquiryPayload, Inquiry } from "../types/inquiry";

export const createInquiry = async (payload: CreateInquiryPayload): Promise<Inquiry> => {
 const { data } = await api.post<Inquiry>("/inquiries/", payload);
 return data;
};

export const fetchMyInquiries = async (): Promise<Inquiry[]> => {
 const { data } = await api.get<Inquiry[]>("/inquiries/");
 return data;
};

export const fetchReceivedInquiries = async (): Promise<Inquiry[]> => {
 const { data } = await api.get<Inquiry[]>("/inquiries/received/");
 return data;
};

export const updateInquiry = async (
 id: number,
 payload: { status?: "NEW" | "REPLIED" | "CLOSED" },
): Promise<Inquiry> => {
 const { data } = await api.patch<Inquiry>(`/inquiries/${id}/`, payload);
 return data;
};
