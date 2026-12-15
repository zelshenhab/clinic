import { z } from "zod";
export const envSchema = z.object({
  NODE_ENV: z
    .enum(["development", "test", "production"])
    // Secure default: a server started without NODE_ENV behaves as production.
    .default("production"),
  DEV_PHONE_LOGIN: z.enum(["true", "false"]).optional(),
  DASHBOARD_URL: z.url().optional(),
  // Number of reverse proxies in front of the API (Railway, Render, nginx...).
  // Lets rate limiting see the real client IP instead of the proxy's.
  TRUST_PROXY: z.coerce.number().int().min(0).max(5).default(0),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  CORS_ORIGINS: z.string().min(1),
  SUPABASE_URL: z.url(),
  SUPABASE_ANON_KEY: z.string().min(20),
  SUPABASE_SERVICE_ROLE_KEY: z.string().min(20),
});
export type Config = z.infer<typeof envSchema>;
export function loadConfig(): Config {
  return envSchema.parse(process.env);
}
