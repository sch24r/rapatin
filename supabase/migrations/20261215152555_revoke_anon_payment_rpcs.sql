-- Fungsi pembayaran bertahap dibuat ulang tanpa REVOKE: anon bisa memanggilnya
-- (ditolak di dalam fungsi, tapi advisor Supabase memperingatkan).
revoke execute on function public.verify_payment(uuid, boolean, text, integer) from public, anon;
revoke execute on function public.submit_payment_proof(uuid, text, text, text, text) from public, anon;
revoke execute on function public.issue_topup_qris(uuid) from public, anon;
revoke execute on function public.correct_payment_amount(uuid, integer, text) from public, anon;

-- Fungsi baru tidak lagi mewarisi EXECUTE untuk anon.
alter default privileges in schema public revoke execute on functions from anon;
