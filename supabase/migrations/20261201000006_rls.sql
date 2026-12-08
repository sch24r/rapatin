-- =====================================================================
-- 0006 — Row Level Security, pendaftaran akun, izin fungsi.
-- RLS diaktifkan bersama seluruh kebijakannya di file ini.
-- Tabel uang & status hanya berubah lewat RPC (security definer):
-- tidak ada kebijakan INSERT/UPDATE langsung untuk bookings, payments,
-- cancellations, payouts, disputes, reschedule_requests, notifications.
-- =====================================================================

-- Akun baru: profil dibuat otomatis. Dari metadata pendaftaran (user_metadata,
-- bisa diisi klien) peran hanya boleh renter/partner. Admin hanya lewat
-- app_metadata (hanya bisa diisi service role / dashboard / seed).
create function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare v_role public.user_role;
begin
  v_role := case
    when new.raw_app_meta_data ->> 'role' = 'admin' then 'admin'
    when new.raw_user_meta_data ->> 'role' = 'partner' then 'partner'
    else 'renter'
  end;
  insert into public.profiles (id, role, name, email, phone, campus)
  values (
    new.id, v_role,
    coalesce(nullif(new.raw_user_meta_data ->> 'name', ''), split_part(new.email, '@', 1)),
    new.email, new.raw_user_meta_data ->> 'phone', new.raw_user_meta_data ->> 'campus'
  );
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Mitra tidak boleh mengubah kolom verifikasi tempat; admin lewat verify_venue().
create function public.protect_venue_verification()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and not public.is_admin() then
    if tg_op = 'INSERT' then
      new.verification := 'pending'; new.verified_by := null; new.verified_at := null;
      new.verification_note := null; new.rating := 0; new.rating_count := 0;
    elsif new.verification is distinct from old.verification
       or new.verified_by is distinct from old.verified_by
       or new.verified_at is distinct from old.verified_at
       or new.rating is distinct from old.rating
       or new.rating_count is distinct from old.rating_count then
      -- Mengedit tempat yang ditolak mengajukan ulang.
      if old.verification = 'rejected' and new.verification = 'pending' then
        new.verified_by := null; new.verified_at := null; new.verification_note := null;
      else
        raise exception 'forbidden';
      end if;
    end if;
  end if;
  return new;
end $$;

create trigger venues_protect_verification
  before insert or update on public.venues
  for each row execute function public.protect_venue_verification();

-- Mitra tidak boleh memblokir slot yang sudah menahan booking.
create function public.check_slot_block()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if exists (
    select 1 from public.bookings b
    where b.room_id = new.room_id and b.status in ('awaiting_payment', 'awaiting_verification', 'paid')
      and b.starts_at < new.ends_at and new.starts_at < b.ends_at
  ) then
    raise exception 'slot_has_booking';
  end if;
  return new;
end $$;

create trigger slot_blocks_check
  before insert or update on public.slot_blocks
  for each row execute function public.check_slot_block();

-- Slot terisi untuk penyewa lain: hanya rentang waktu, tanpa data booking.
create function public.room_busy_slots(p_room_id uuid, p_from timestamptz, p_to timestamptz)
returns table (starts_at timestamptz, ends_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select b.starts_at, b.ends_at from public.bookings b
  where b.room_id = p_room_id and b.status in ('awaiting_payment', 'awaiting_verification', 'paid')
    and b.starts_at < p_to and p_from < b.ends_at
  union all
  select sb.starts_at, sb.ends_at from public.slot_blocks sb
  where sb.room_id = p_room_id and not sb.weekly_repeat and sb.starts_at < p_to and p_from < sb.ends_at
  union all
  -- Blok mingguan: satu baris per hari yang cocok di rentang (jam dinding WIB).
  select w.starts_at, w.ends_at from (
    select
      ((g.day + (sb.starts_at at time zone 'Asia/Jakarta')::time) at time zone 'Asia/Jakarta') as starts_at,
      ((g.day + (sb.ends_at at time zone 'Asia/Jakarta')::time) at time zone 'Asia/Jakarta') as ends_at
    from public.slot_blocks sb
    cross join lateral (
      select ((p_from at time zone 'Asia/Jakarta')::date + n)::timestamp as day
      from generate_series(0, (p_to at time zone 'Asia/Jakarta')::date - (p_from at time zone 'Asia/Jakarta')::date) n
    ) g
    where sb.room_id = p_room_id and sb.weekly_repeat
      and extract(isodow from g.day) = extract(isodow from sb.starts_at at time zone 'Asia/Jakarta')
  ) w
  where w.starts_at < p_to and p_from < w.ends_at
$$;

-- QRIS aktif untuk penyewa (tanpa rekening transfer keluar).
create function public.get_qris()
returns table (qris_emv text, merchant_name text, nmid text, updated_at timestamptz)
language sql stable security definer set search_path = ''
as $$ select qris_emv, merchant_name, nmid, updated_at from public.payment_settings $$;

-- ---------------------------------------------------------------------
-- Aktifkan RLS
-- ---------------------------------------------------------------------
alter table public.platform_settings enable row level security;
alter table public.payment_settings enable row level security;
alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.venues enable row level security;
alter table public.venue_contacts enable row level security;
alter table public.rooms enable row level security;
alter table public.menu_items enable row level security;
alter table public.promos enable row level security;
alter table public.promo_rooms enable row level security;
alter table public.slot_blocks enable row level security;
alter table public.bookings enable row level security;
alter table public.payments enable row level security;
alter table public.cancellations enable row level security;
alter table public.payouts enable row level security;
alter table public.reschedule_requests enable row level security;
alter table public.disputes enable row level security;
alter table public.partner_penalties enable row level security;
alter table public.ratings enable row level security;
alter table public.notifications enable row level security;
alter table public.support_threads enable row level security;
alter table public.support_messages enable row level security;
alter table public.admin_logs enable row level security;

-- Bantu: id tempat milik mitra yang login (dibungkus select agar dihitung sekali).
create function public.my_venue_ids()
returns setof uuid
language sql stable security definer set search_path = ''
as $$ select id from public.venues where partner_id = (select auth.uid()) $$;

-- platform_settings: baca saja
create policy platform_settings_read on public.platform_settings
  for select to authenticated using (true);

-- payment_settings: hanya admin (penyewa lewat get_qris())
create policy payment_settings_admin_read on public.payment_settings
  for select to authenticated using ((select public.is_admin()));

-- profiles
create policy profiles_self_read on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy profiles_admin_read on public.profiles
  for select to authenticated using ((select public.is_admin()));
create policy profiles_partner_reads_renters on public.profiles
  for select to authenticated using (
    exists (select 1 from public.bookings b
            where b.renter_id = profiles.id and b.venue_id in (select public.my_venue_ids()))
  );
create policy profiles_self_update on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- organizations
create policy organizations_owner_all on public.organizations
  for all to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy organizations_admin_read on public.organizations
  for select to authenticated using ((select public.is_admin()));
create policy organizations_partner_read on public.organizations
  for select to authenticated using (
    exists (select 1 from public.bookings b
            where b.organization_id = organizations.id and b.venue_id in (select public.my_venue_ids()))
  );

-- venues
create policy venues_read on public.venues
  for select to authenticated using (
    verification = 'verified' or partner_id = (select auth.uid()) or (select public.is_admin())
  );
create policy venues_partner_insert on public.venues
  for insert to authenticated with check (
    partner_id = (select auth.uid()) and (select public.app_role()) = 'partner'
  );
create policy venues_partner_update on public.venues
  for update to authenticated
  using (partner_id = (select auth.uid())) with check (partner_id = (select auth.uid()));

-- venue_contacts: kontak tersembunyi sampai booking lunas
create policy venue_contacts_read on public.venue_contacts
  for select to authenticated using (
    venue_id in (select public.my_venue_ids())
    or (select public.is_admin())
    or (select public.renter_may_see_contact(venue_id))
  );
create policy venue_contacts_partner_write on public.venue_contacts
  for all to authenticated
  using (venue_id in (select public.my_venue_ids()))
  with check (venue_id in (select public.my_venue_ids()));

-- rooms, menu_items, promos, promo_rooms: terlihat bila tempat terverifikasi/milik sendiri/admin
create policy rooms_read on public.rooms
  for select to authenticated using (
    venue_id in (select public.my_venue_ids()) or (select public.is_admin())
    or exists (select 1 from public.venues v where v.id = rooms.venue_id and v.verification = 'verified')
  );
create policy rooms_partner_write on public.rooms
  for all to authenticated
  using (venue_id in (select public.my_venue_ids()))
  with check (venue_id in (select public.my_venue_ids()));

create policy menu_items_read on public.menu_items
  for select to authenticated using (
    venue_id in (select public.my_venue_ids()) or (select public.is_admin())
    or exists (select 1 from public.venues v where v.id = menu_items.venue_id and v.verification = 'verified')
  );
create policy menu_items_partner_write on public.menu_items
  for all to authenticated
  using (venue_id in (select public.my_venue_ids()))
  with check (venue_id in (select public.my_venue_ids()));

create policy promos_read on public.promos
  for select to authenticated using (
    venue_id in (select public.my_venue_ids()) or (select public.is_admin())
    or exists (select 1 from public.venues v where v.id = promos.venue_id and v.verification = 'verified')
  );
create policy promos_partner_write on public.promos
  for all to authenticated
  using (venue_id in (select public.my_venue_ids()))
  with check (venue_id in (select public.my_venue_ids()));

create policy promo_rooms_read on public.promo_rooms
  for select to authenticated using (true);
create policy promo_rooms_partner_write on public.promo_rooms
  for all to authenticated
  using (exists (select 1 from public.promos p where p.id = promo_id and p.venue_id in (select public.my_venue_ids())))
  with check (exists (select 1 from public.promos p where p.id = promo_id and p.venue_id in (select public.my_venue_ids())));

-- slot_blocks: mitra pemilik & admin (penyewa melihat lewat room_busy_slots)
create policy slot_blocks_partner_all on public.slot_blocks
  for all to authenticated
  using (exists (select 1 from public.rooms r where r.id = room_id and r.venue_id in (select public.my_venue_ids())))
  with check (exists (select 1 from public.rooms r where r.id = room_id and r.venue_id in (select public.my_venue_ids())));
create policy slot_blocks_admin_read on public.slot_blocks
  for select to authenticated using ((select public.is_admin()));

-- bookings (tanpa INSERT/UPDATE langsung)
create policy bookings_renter_read on public.bookings
  for select to authenticated using (renter_id = (select auth.uid()));
create policy bookings_partner_read on public.bookings
  for select to authenticated using (venue_id in (select public.my_venue_ids()));
create policy bookings_admin_read on public.bookings
  for select to authenticated using ((select public.is_admin()));

-- payments: penyewa pemilik booking & admin (mitra tidak melihat bukti)
create policy payments_renter_read on public.payments
  for select to authenticated using (
    exists (select 1 from public.bookings b where b.id = booking_id and b.renter_id = (select auth.uid()))
  );
create policy payments_admin_read on public.payments
  for select to authenticated using ((select public.is_admin()));

create policy cancellations_read on public.cancellations
  for select to authenticated using (
    (select public.is_admin())
    or exists (select 1 from public.bookings b where b.id = booking_id
               and (b.renter_id = (select auth.uid()) or b.venue_id in (select public.my_venue_ids())))
  );

create policy payouts_partner_read on public.payouts
  for select to authenticated using (partner_id = (select auth.uid()));
create policy payouts_admin_read on public.payouts
  for select to authenticated using ((select public.is_admin()));

create policy reschedule_read on public.reschedule_requests
  for select to authenticated using (
    (select public.is_admin())
    or exists (select 1 from public.bookings b where b.id = booking_id
               and (b.renter_id = (select auth.uid()) or b.venue_id in (select public.my_venue_ids())))
  );

-- disputes: pelapor, mitra (hanya laporan penyewa), admin
create policy disputes_read on public.disputes
  for select to authenticated using (
    reporter_id = (select auth.uid())
    or (select public.is_admin())
    or (reporter_role = 'renter' and exists (
         select 1 from public.bookings b where b.id = booking_id and b.venue_id in (select public.my_venue_ids())))
  );

create policy penalties_read on public.partner_penalties
  for select to authenticated using (partner_id = (select auth.uid()) or (select public.is_admin()));

-- ratings: publik untuk pengguna login; penyewa menulis untuk booking selesai miliknya
create policy ratings_read on public.ratings
  for select to authenticated using (true);
create policy ratings_renter_insert on public.ratings
  for insert to authenticated with check (
    exists (select 1 from public.bookings b where b.id = booking_id
            and b.renter_id = (select auth.uid()) and b.status = 'completed')
  );

-- notifications: milik sendiri (tandai dibaca lewat RPC)
create policy notifications_own_read on public.notifications
  for select to authenticated using (recipient_id = (select auth.uid()));

-- bantuan
create policy support_threads_own on public.support_threads
  for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy support_threads_insert on public.support_threads
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy support_threads_admin_update on public.support_threads
  for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy support_messages_read on public.support_messages
  for select to authenticated using (
    (select public.is_admin())
    or exists (select 1 from public.support_threads t where t.id = thread_id and t.user_id = (select auth.uid()))
  );
create policy support_messages_insert on public.support_messages
  for insert to authenticated with check (
    sender_id = (select auth.uid()) and (
      (select public.is_admin())
      or exists (select 1 from public.support_threads t where t.id = thread_id and t.user_id = (select auth.uid()))
    )
  );

create policy admin_logs_read on public.admin_logs
  for select to authenticated using ((select public.is_admin()));

-- ---------------------------------------------------------------------
-- Izin fungsi: RPC untuk pengguna login; fungsi internal tidak boleh dipanggil klien.
-- ---------------------------------------------------------------------
revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated;
revoke execute on function
  public.notify_user(uuid, public.notification_type, text, text, uuid),
  public.log_admin(text, text, text, text),
  public.run_scheduled_jobs(),
  public.handle_new_user(),
  public.forbid_role_change(),
  public.protect_venue_verification(),
  public.check_slot_block()
from authenticated;

-- Hak tabel: klien hanya lewat PostgREST sesuai kebijakan di atas.
revoke all on all tables in schema public from anon;
