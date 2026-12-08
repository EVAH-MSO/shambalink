export type QualityGrade = "GRADE_1" | "GRADE_2" | "STANDARD";
export type DemandStatus = "OPEN" | "CLOSED";

export interface DemandRequest {
 id: number;
 buyer: number;
 buyer_username: string;
 buyer_county: string;
 produce_name: string;
 quantity_kg: string;
 quality_grade: QualityGrade;
 target_price_per_kg: string;
 delivery_location: string;
 required_date: string;
 status: DemandStatus;
 notes: string;
 created_at: string;
}

export interface CreateDemandPayload {
 produce_name: string;
 quantity_kg: string;
 quality_grade: QualityGrade;
 target_price_per_kg: string;
 delivery_location: string;
 required_date: string;
 notes?: string;
}
