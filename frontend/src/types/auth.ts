export type UserRole = "FARMER" | "BUYER" | "AGGREGATOR" | "ADMIN";

export interface UserProfile {
 id: number;
 username: string;
 email: string;
 role: UserRole;
 phone_number: string;
 county: string;
 is_verified: boolean;
}

export interface RegisterPayload {
 username: string;
 email: string;
 password: string;
 role: Exclude<UserRole, "ADMIN">;
 phone_number: string;
 county: string;
}

export interface LoginPayload {
 username: string;
 password: string;
}

export interface AuthTokens {
 access: string;
 refresh: string;
}
