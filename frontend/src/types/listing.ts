export type Unit = "KG" | "BUNCH" | "BAG" | "CRATE" | "PIECE";
export type QualityGrade = "GRADE_1" | "GRADE_2" | "STANDARD";
export type ListingStatus = "ACTIVE" | "SOLD_OUT" | "PAUSED";

export interface Category {
 id: number;
 name: string;
 slug: string;
}

export interface FarmerInfo {
 id: number;
 username: string;
 county: string;
 phone_number: string;
 role: string;
 farm_name: string;
 profile_photo: string | null;
 whatsapp: string;
}

export interface ListingImage {
 id: number;
 image: string;
 is_cover: boolean;
 order: number;
}

export interface Listing {
 id: number;
 title: string;
 description: string;
 price_per_unit: string;
 unit: Unit;
 quantity_available: string;
 quality_grade: QualityGrade;
 county: string;
 location_detail: string;
 is_organic: boolean;
 available_from: string | null;
 status: ListingStatus;
 created_at: string;
 farmer: FarmerInfo;
 category: Category | null;
 images: ListingImage[];
 cover_image: string | null;
}

export interface CreateListingPayload {
 title: string;
 description?: string;
 price_per_unit: string;
 unit: Unit;
 quantity_available: string;
 quality_grade: QualityGrade;
 county: string;
 location_detail?: string;
 is_organic?: boolean;
 category_id?: number | null;
}
