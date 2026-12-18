import type { SupabaseClient } from "@supabase/supabase-js";
/**
 * Durable, idempotent in-app reminders and waitlist offers; no external delivery.
 * In production the database also runs this every minute via pg_cron
 * (migration 015), which is what keeps it working on serverless hosts such as
 * Vercel. Both may run: the database function takes a lock and de-duplicates.
 */
export function startPatientJobs(db: SupabaseClient, intervalMs = 60_000) {
  let running = false;
  let stopped = false;
  const run = async () => {
    if (running || stopped) return;
    running = true;
    try {
      const { error } = await db
        .rpc("process_patient_jobs")
        .abortSignal(AbortSignal.timeout(15_000));
      if (error)
        console.warn(
          "Patient notification jobs unavailable; check database migrations.",
        );
    } catch {
      console.warn(
        "Patient notification jobs unavailable; retrying next interval.",
      );
    } finally {
      running = false;
    }
  };
  void run();
  const timer = setInterval(() => void run(), intervalMs);
  timer.unref();
  return () => {
    stopped = true;
    clearInterval(timer);
  };
}
