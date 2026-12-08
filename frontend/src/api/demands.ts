import apiClient from "./client";
import type { CreateDemandPayload, DemandRequest } from "../types/demand";

export async function fetchDemandRequests(): Promise<DemandRequest[]> {
 const response = await apiClient.get<DemandRequest[]>("/demands/");
 return response.data;
}

export async function createDemandRequest(
 payload: CreateDemandPayload,
): Promise<DemandRequest> {
 const response = await apiClient.post<DemandRequest>("/demands/", payload);
 return response.data;
}
