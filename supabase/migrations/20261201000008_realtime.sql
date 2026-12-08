-- =====================================================================
-- 0008 — Realtime (Postgres Changes). RLS tetap berlaku pada tiap event.
-- =====================================================================
alter publication supabase_realtime add table
  public.bookings, public.notifications, public.reschedule_requests,
  public.disputes, public.payouts, public.cancellations;
