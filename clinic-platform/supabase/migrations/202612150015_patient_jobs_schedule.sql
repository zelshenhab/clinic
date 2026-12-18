begin;
-- Run appointment reminders and waitlist offers from the database every minute.
-- Serverless hosts (Vercel) do not keep the API process alive, so its in-process
-- timer cannot be relied on there. process_patient_jobs() takes an advisory lock
-- and de-duplicates every notification by event key, so the API timer and this
-- schedule can both run safely (Docker/local keep working unchanged).
--
-- Where pg_cron is unavailable (for example local test databases) this migration
-- only logs a notice and the API timer remains the scheduler.
do $$
begin
 if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
  raise notice 'pg_cron not available: patient jobs keep running from the API process';
  return;
 end if;
 create extension if not exists pg_cron with schema pg_catalog;
 -- Re-running replaces the jobs instead of adding duplicates.
 perform cron.unschedule(jobid) from cron.job
  where jobname in ('clinic-patient-jobs', 'clinic-cron-history-cleanup');
 perform cron.schedule(
  'clinic-patient-jobs',
  '* * * * *',
  'select public.process_patient_jobs()'
 );
 -- pg_cron logs every run; keep a week so the history table stays small.
 perform cron.schedule(
  'clinic-cron-history-cleanup',
  '17 3 * * *',
  $job$delete from cron.job_run_details where end_time < now() - interval '7 days'$job$
 );
end
$$;
commit;
