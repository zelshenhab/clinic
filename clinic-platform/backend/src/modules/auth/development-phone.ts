import { createHmac } from "node:crypto";
import { Router } from "express";
import rateLimit from "express-rate-limit";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { z } from "zod";
import type { Config } from "../../config/env.js";
import { AppError } from "../../common/errors/app-error.js";

export const demoPhone = "+12025550123";
const demoEmail = "clinic-local-demo-12025550123@example.invalid";
const phoneSchema = z.object({ phone: z.literal(demoPhone) }).strict();
const verifySchema = phoneSchema.extend({ code: z.string().regex(/^\d{6}$/) });
const unavailable = () => new AppError(503, "AUTH_UNAVAILABLE", "Development sign-in unavailable");

/** A real, isolated Supabase patient session; never signs the service client in. */
export async function developmentSession(db: SupabaseClient, client: SupabaseClient, secret: string) {
  const password = createHmac("sha256", secret).update("clinic-local-demo-patient-v1").digest("base64url");
  let result = await client.auth.signInWithPassword({ email: demoEmail, password });
  if (result.error) {
    if (result.error.code !== "invalid_credentials") throw unavailable();
    const created = await db.auth.admin.createUser({
      email: demoEmail, phone: demoPhone, password,
      email_confirm: true, phone_confirm: true,
      app_metadata: { clinic_local_demo: true },
    });
    if (created.error && !["email_exists", "phone_exists", "user_already_exists"].includes(created.error.code ?? "")) throw unavailable();
    result = await client.auth.signInWithPassword({ email: demoEmail, password });
  }
  const { user, session } = result.data;
  if (result.error || !user || !session || user.app_metadata.clinic_local_demo !== true || user.email !== demoEmail || user.phone?.replace(/^\+/, "") !== demoPhone.slice(1)) throw unavailable();
  const staff = await db.from("staff_memberships").select("id").eq("user_id", user.id).eq("active", true).limit(1);
  if (staff.error || staff.data?.length) throw unavailable();
  return { phone: demoPhone, access_token: session.access_token, refresh_token: session.refresh_token };
}

export function developmentPhoneRoutes(config: Config, db: SupabaseClient) {
  const router = Router();
  // Both an explicit flag and development environment are required. Never trust forwarded IPs.
  if (config.NODE_ENV !== "development" || config.DEV_PHONE_LOGIN !== "true") return router;
  router.use((req, res, next) => {
    if (!["127.0.0.1", "::1", "::ffff:127.0.0.1"].includes(req.socket.remoteAddress ?? ""))
      throw new AppError(404, "NOT_FOUND", "Resource not found");
    res.setHeader("Cache-Control", "no-store");
    next();
  });
  router.use(rateLimit({ windowMs: 60_000, limit: 10, standardHeaders: "draft-8", legacyHeaders: false }));
  router.post("/otp", (req, res) => {
    phoneSchema.parse(req.body);
    res.json({ success: true, data: { sent: false, development: true }, message: "Use the local development code" });
  });
  router.post("/verify", async (req, res) => {
    const input = verifySchema.parse(req.body);
    if (input.code !== "123456") throw new AppError(400, "OTP_INVALID", "Invalid development code");
    const client = createClient(config.SUPABASE_URL, config.SUPABASE_ANON_KEY, { auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false } });
    res.json({ success: true, data: await developmentSession(db, client, config.SUPABASE_SERVICE_ROLE_KEY), message: "Development patient signed in" });
  });
  return router;
}
