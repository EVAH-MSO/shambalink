import apiClient from "./client";
import type {
 AuthTokens,
 LoginPayload,
 RegisterPayload,
 UserProfile,
} from "../types/auth";

export async function registerUser(
 payload: RegisterPayload,
): Promise<UserProfile> {
 const response = await apiClient.post<UserProfile>(
  "/auth/register/",
  payload,
 );
 return response.data;
}

export async function loginUser(payload: LoginPayload): Promise<AuthTokens> {
 const response = await apiClient.post<AuthTokens>("/auth/login/", payload);
 return response.data;
}

export async function fetchCurrentUser(): Promise<UserProfile> {
 const response = await apiClient.get<UserProfile>("/auth/me/");
 return response.data;
}
