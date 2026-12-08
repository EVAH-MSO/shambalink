import type { Listing } from "./listing";

export interface Inquiry {
 id: number;
 listing: number;
 listing_detail: Listing;
 buyer: number;
 buyer_username: string;
 message: string;
 quantity_needed: string | null;
 phone: string;
 status: "NEW" | "REPLIED" | "CLOSED";
 created_at: string;
}

export interface CreateInquiryPayload {
 listing: number;
 message: string;
 quantity_needed?: string;
 phone?: string;
}
