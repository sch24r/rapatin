-- Auto-refresh di aplikasi: tabel yang dibaca layar tetapi belum ada di
-- publikasi realtime. RLS tetap berlaku pada event, jadi tiap pengguna hanya
-- menerima baris yang boleh dibacanya (profil: diri sendiri/admin/mitra atas
-- penyewanya; pengaturan pembayaran, versi QRIS, log: admin).
do $$
declare t text;
begin
  foreach t in array array[
    'payment_settings', 'qris_versions', 'recipient_corrections',
    'payout_account_changes', 'profiles', 'admin_logs'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
