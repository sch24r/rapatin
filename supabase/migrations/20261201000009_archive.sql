-- =====================================================================
-- 0009 · "Hapus" = arsip. Riwayat (booking, uang, log, rating) tidak pernah
-- dihapus. Penyewa/mitra/admin mengarsipkan lewat RPC; baris tetap ada.
-- =====================================================================

alter table public.profiles       add column deleted_at   timestamptz;
alter table public.profiles       add column suspended_at timestamptz;
alter table public.profiles       add column suspend_reason text;
alter table public.organizations  add column archived_at  timestamptz;
alter table public.venues         add column archived_at  timestamptz;
alter table public.venues         add column archived_by  uuid references public.profiles (id);
alter table public.venues         add column archive_reason text;
alter table public.rooms          add column archived_at  timestamptz;
alter table public.promos         add column archived_at  timestamptz;
alter table public.notifications  add column dismissed_at timestamptz;

-- Kolom arsip hanya boleh berubah lewat RPC di bawah (flag transaksi).
create function public.protect_archive_columns()
returns trigger
language plpgsql set search_path = ''
as $$
declare v_new timestamptz; v_old timestamptz;
begin
  if (select auth.uid()) is null
     or coalesce(current_setting('app.archiving', true), '') = 'on' then
    return new;
  end if;
  if tg_table_name = 'profiles' then
    v_new := new.deleted_at;
    v_old := case when tg_op = 'UPDATE' then old.deleted_at end;
  else
    v_new := new.archived_at;
    v_old := case when tg_op = 'UPDATE' then old.archived_at end;
  end if;
  if v_new is distinct from v_old then raise exception 'forbidden'; end if;
  if tg_table_name = 'profiles' then
    if new.suspended_at is distinct from (case when tg_op = 'UPDATE' then old.suspended_at end)
       or new.suspend_reason is distinct from (case when tg_op = 'UPDATE' then old.suspend_reason end) then
      raise exception 'forbidden';
    end if;
  elsif tg_table_name = 'venues' then
    if new.archived_by is distinct from (case when tg_op = 'UPDATE' then old.archived_by end)
       or new.archive_reason is distinct from (case when tg_op = 'UPDATE' then old.archive_reason end) then
      raise exception 'forbidden';
    end if;
  end if;
  return new;
end $$;

create trigger profiles_protect_archive before insert or update on public.profiles
  for each row execute function public.protect_archive_columns();
create trigger organizations_protect_archive before insert or update on public.organizations
  for each row execute function public.protect_archive_columns();
create trigger venues_protect_archive before insert or update on public.venues
  for each row execute function public.protect_archive_columns();
create trigger rooms_protect_archive before insert or update on public.rooms
  for each row execute function public.protect_archive_columns();
create trigger promos_protect_archive before insert or update on public.promos
  for each row execute function public.protect_archive_columns();

-- Hapus langsung tidak diizinkan untuk tabel yang punya riwayat: pecah
-- kebijakan "for all" menjadi insert/update (hapus lewat RPC arsip).
drop policy organizations_owner_all on public.organizations;
create policy organizations_owner_select on public.organizations
  for select to authenticated using (owner_id = (select auth.uid()));
create policy organizations_owner_insert on public.organizations
  for insert to authenticated with check (owner_id = (select auth.uid()));
create policy organizations_owner_update on public.organizations
  for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

drop policy rooms_partner_write on public.rooms;
create policy rooms_partner_insert on public.rooms
  for insert to authenticated with check (venue_id in (select public.my_venue_ids()));
create policy rooms_partner_update on public.rooms
  for update to authenticated
  using (venue_id in (select public.my_venue_ids()))
  with check (venue_id in (select public.my_venue_ids()));

drop policy promos_partner_write on public.promos;
create policy promos_partner_insert on public.promos
  for insert to authenticated with check (venue_id in (select public.my_venue_ids()));
create policy promos_partner_update on public.promos
  for update to authenticated
  using (venue_id in (select public.my_venue_ids()))
  with check (venue_id in (select public.my_venue_ids()));

-- Penyewa tetap bisa membaca tempat/ruang yang pernah ia booking (riwayat),
-- walau sudah diarsipkan. Helper security definer menghindari rekursi RLS.
create function public.renter_booked_venue(p_venue_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.bookings b
  where b.venue_id = p_venue_id and b.renter_id = (select auth.uid())) $$;
revoke execute on function public.renter_booked_venue(uuid) from public, anon;
grant execute on function public.renter_booked_venue(uuid) to authenticated;

-- Tempat/ruang/menu/promo yang diarsipkan tidak terlihat penyewa baru.
drop policy venues_read on public.venues;
create policy venues_read on public.venues
  for select to authenticated using (
    (verification = 'verified' and archived_at is null)
    or partner_id = (select auth.uid()) or (select public.is_admin())
    or (select public.renter_booked_venue(id))
  );
drop policy rooms_read on public.rooms;
create policy rooms_read on public.rooms
  for select to authenticated using (
    venue_id in (select public.my_venue_ids()) or (select public.is_admin())
    or (rooms.archived_at is null and exists (select 1 from public.venues v
        where v.id = rooms.venue_id and v.verification = 'verified' and v.archived_at is null))
    or (select public.renter_booked_venue(venue_id))
  );
drop policy menu_items_read on public.menu_items;
create policy menu_items_read on public.menu_items
  for select to authenticated using (
    venue_id in (select public.my_venue_ids()) or (select public.is_admin())
    or exists (select 1 from public.venues v
               where v.id = menu_items.venue_id and v.verification = 'verified' and v.archived_at is null)
  );
drop policy promos_read on public.promos;
create policy promos_read on public.promos
  for select to authenticated using (
    venue_id in (select public.my_venue_ids()) or (select public.is_admin())
    or exists (select 1 from public.venues v
               where v.id = promos.venue_id and v.verification = 'verified' and v.archived_at is null)
  );

-- Notifikasi yang disembunyikan tidak dibaca lagi.
drop policy notifications_own_read on public.notifications;
create policy notifications_own_read on public.notifications
  for select to authenticated
  using (recipient_id = (select auth.uid()) and dismissed_at is null);

-- Booking baru ditolak untuk tempat/ruang yang diarsipkan atau dinonaktifkan.
create function public.guard_booking_target()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from public.rooms r join public.venues v on v.id = r.venue_id
             where r.id = new.room_id and (r.archived_at is not null or v.archived_at is not null)) then
    raise exception 'room_unavailable';
  end if;
  return new;
end $$;
create trigger bookings_guard_target before insert on public.bookings
  for each row execute function public.guard_booking_target();

-- Booking yang belum final (menahan tempat/ruang/organisasi/dana).
create function public.booking_is_open(p_status public.booking_status)
returns boolean language sql immutable set search_path = ''
as $$ select p_status not in ('completed', 'rejected', 'expired', 'cancelled', 'no_show') $$;

-- ---------------------------------------------------------------------
-- RPC arsip
-- ---------------------------------------------------------------------
create function public.archive_organization(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_codes text;
begin
  if not exists (select 1 from public.organizations where id = p_id and owner_id = (select auth.uid())) then
    raise exception 'forbidden';
  end if;
  select string_agg(c.code, ', ') into v_codes from (
    select b.code from public.bookings b
    where b.organization_id = p_id and public.booking_is_open(b.status)
    order by b.starts_at limit 5) c;
  if v_codes is not null then
    raise exception 'org_in_use: %', v_codes;
  end if;
  perform set_config('app.archiving', 'on', true);
  update public.organizations set archived_at = now() where id = p_id and archived_at is null;
  perform set_config('app.archiving', 'off', true);
end $$;

create function public.archive_room(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_codes text;
begin
  if not exists (select 1 from public.rooms where id = p_id and venue_id in (select public.my_venue_ids())) then
    raise exception 'forbidden';
  end if;
  select string_agg(c.code, ', ') into v_codes from (
    select b.code from public.bookings b
    where b.room_id = p_id and public.booking_is_open(b.status)
    order by b.starts_at limit 5) c;
  if v_codes is not null then
    raise exception 'room_in_use: %', v_codes;
  end if;
  perform set_config('app.archiving', 'on', true);
  update public.rooms set archived_at = now(), is_active = false where id = p_id and archived_at is null;
  perform set_config('app.archiving', 'off', true);
end $$;

create function public.archive_promo(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not exists (select 1 from public.promos where id = p_id and venue_id in (select public.my_venue_ids())) then
    raise exception 'forbidden';
  end if;
  perform set_config('app.archiving', 'on', true);
  update public.promos set archived_at = now(), is_active = false where id = p_id and archived_at is null;
  perform set_config('app.archiving', 'off', true);
end $$;

-- Mitra menutup tempatnya sendiri, atau admin menyuspend (alasan wajib, dilog).
create function public.archive_venue(p_venue_id uuid, p_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_admin boolean := public.is_admin(); v_codes text;
begin
  if not exists (select 1 from public.venues where id = p_venue_id) then
    raise exception 'venue_not_found';
  end if;
  if not v_admin and p_venue_id not in (select public.my_venue_ids()) then
    raise exception 'forbidden';
  end if;
  if v_admin and btrim(coalesce(p_reason, '')) = '' then
    raise exception 'reason_required';
  end if;
  select string_agg(c.code, ', ') into v_codes from (
    select b.code from public.bookings b
    where b.venue_id = p_venue_id and public.booking_is_open(b.status)
    order by b.starts_at limit 5) c;
  if v_codes is not null then
    raise exception 'venue_in_use: %', v_codes;
  end if;
  perform set_config('app.archiving', 'on', true);
  update public.venues set archived_at = now(), archived_by = (select auth.uid()),
    archive_reason = case when v_admin then btrim(p_reason) end
  where id = p_venue_id and archived_at is null;
  if v_admin then
    perform public.log_admin('suspend_venue', 'venues', p_venue_id::text, p_reason);
  end if;
  perform set_config('app.archiving', 'off', true);
end $$;

create function public.dismiss_notification(p_id uuid)
returns void
language sql security definer set search_path = ''
as $$
  update public.notifications set dismissed_at = now(), read_at = coalesce(read_at, now())
  where id = p_id and recipient_id = (select auth.uid()) and dismissed_at is null
$$;

create function public.dismiss_all_notifications()
returns void
language sql security definer set search_path = ''
as $$
  update public.notifications set dismissed_at = now(), read_at = coalesce(read_at, now())
  where recipient_id = (select auth.uid()) and dismissed_at is null
$$;

-- Hapus akun = anonimkan + arsip + blokir login. Riwayat booking/uang tetap.
create function public.delete_account()
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_uid uuid := (select auth.uid()); v_codes text;
begin
  if v_uid is null or public.is_admin() then raise exception 'forbidden'; end if;
  select string_agg(c.code, ', ') into v_codes from (
    select b.code from public.bookings b
    where (b.renter_id = v_uid or b.venue_id in (select id from public.venues where partner_id = v_uid)) and public.booking_is_open(b.status)
    order by b.starts_at limit 5) c;
  if v_codes is not null then
    raise exception 'account_in_use: %', v_codes;
  end if;
  if exists (select 1 from public.payouts p
             where p.partner_id = v_uid and p.status in ('held', 'ready')) then
    raise exception 'account_in_use';
  end if;
  perform set_config('app.archiving', 'on', true);
  update public.organizations set archived_at = now() where owner_id = v_uid and archived_at is null;
  update public.venues set archived_at = now() where partner_id = v_uid and archived_at is null;
  update public.profiles set
    name = 'Pengguna terhapus', email = 'deleted-' || id::text || '@deleted.invalid',
    phone = null, campus = null, partner_position = null, avatar_path = null,
    bank_name = null, bank_account_number = null, bank_account_name = null,
    deleted_at = now()
  where id = v_uid;
  -- Blokir login dan lepaskan email supaya bisa didaftarkan ulang.
  update auth.users set banned_until = 'infinity',
    email = 'deleted-' || id::text || '@deleted.invalid', raw_user_meta_data = '{}'
  where id = v_uid;
  perform set_config('app.archiving', 'off', true);
end $$;

-- Buka kembali: admin bebas; mitra hanya bila ia sendiri yang menutup.
create function public.reopen_venue(p_venue_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_admin boolean := public.is_admin(); v_v public.venues; v_by_admin boolean;
begin
  select * into v_v from public.venues where id = p_venue_id for update;
  if not found then raise exception 'venue_not_found'; end if;
  if not v_admin and v_v.partner_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  if v_v.archived_at is null then raise exception 'venue_not_archived'; end if;
  select coalesce((select role = 'admin' from public.profiles where id = v_v.archived_by), false) into v_by_admin;
  if not v_admin and v_by_admin then raise exception 'venue_suspended'; end if;
  if exists (select 1 from public.profiles where id = v_v.partner_id and deleted_at is not null) then
    raise exception 'forbidden';
  end if;
  perform set_config('app.archiving', 'on', true);
  update public.venues set archived_at = null, archived_by = null, archive_reason = null where id = p_venue_id;
  if v_admin then perform public.log_admin('reopen_venue', 'venues', p_venue_id::text); end if;
  perform set_config('app.archiving', 'off', true);
end $$;

-- Suspend/aktifkan akun (admin). Memblokir login lewat auth.users.banned_until.
create function public.set_user_suspended(p_user_id uuid, p_suspend boolean, p_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_role public.user_role;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select role into v_role from public.profiles where id = p_user_id;
  if not found then raise exception 'not_found'; end if;
  if v_role = 'admin' then raise exception 'cannot_suspend_admin'; end if;
  if p_suspend and btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  perform set_config('app.archiving', 'on', true);
  update public.profiles set
    suspended_at = case when p_suspend then now() end,
    suspend_reason = case when p_suspend then btrim(p_reason) end
  where id = p_user_id;
  update auth.users set banned_until = case when p_suspend then 'infinity'::timestamptz end where id = p_user_id;
  perform public.log_admin(case when p_suspend then 'suspend_user' else 'reactivate_user' end,
    'profiles', p_user_id::text, p_reason);
  perform set_config('app.archiving', 'off', true);
end $$;

revoke execute on function
  public.reopen_venue(uuid), public.set_user_suspended(uuid, boolean, text)
  from public, anon;
grant execute on function
  public.reopen_venue(uuid), public.set_user_suspended(uuid, boolean, text)
  to authenticated;

revoke execute on function
  public.archive_organization(uuid), public.archive_room(uuid), public.archive_promo(uuid),
  public.archive_venue(uuid, text), public.dismiss_notification(uuid),
  public.dismiss_all_notifications(), public.delete_account(),
  public.booking_is_open(public.booking_status)
  from public, anon;
grant execute on function
  public.archive_organization(uuid), public.archive_room(uuid), public.archive_promo(uuid),
  public.archive_venue(uuid, text), public.dismiss_notification(uuid),
  public.dismiss_all_notifications(), public.delete_account(),
  public.booking_is_open(public.booking_status)
  to authenticated;

-- ---------------------------------------------------------------------
-- Bucket avatar: publik dibaca, pemilik menulis/mengganti/menghapus di foldernya.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy avatars_owner_insert on storage.objects
  for insert to authenticated with check (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy avatars_owner_update on storage.objects
  for update to authenticated using (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy avatars_owner_delete on storage.objects
  for delete to authenticated using (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- ---------------------------------------------------------------------
-- Rating: hanya lewat RPC; rata-rata tempat dihitung ulang di server.
-- ---------------------------------------------------------------------
create or replace function public.protect_venue_verification()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if coalesce(current_setting('app.venue_stats', true), '') = 'on' then
    return new;  -- hanya rate_booking() yang boleh mengubah rating
  end if;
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
    -- Mengubah data tempat yang sudah terverifikasi (nama, alamat, dst.) tidak
    -- memicu verifikasi ulang.
  end if;
  return new;
end $$;

drop policy ratings_renter_insert on public.ratings;

create function public.rate_booking(
  p_booking_id uuid, p_value integer, p_labels text[] default '{}', p_comment text default null,
  p_anonymous boolean default false
) returns public.ratings
language plpgsql security definer set search_path = ''
as $$
declare v_b public.bookings; v_r public.ratings;
begin
  select * into v_b from public.bookings where id = p_booking_id;
  if not found then raise exception 'booking_not_found'; end if;
  if v_b.renter_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  if v_b.status <> 'completed' then raise exception 'not_completed'; end if;
  if p_value is null or p_value not between 1 and 5 then raise exception 'invalid_rating'; end if;
  if exists (select 1 from public.ratings where booking_id = p_booking_id) then
    raise exception 'already_rated';
  end if;
  insert into public.ratings (booking_id, value, labels, comment, anonymous)
  values (p_booking_id, p_value, coalesce(p_labels, '{}'), nullif(btrim(coalesce(p_comment, '')), ''),
          coalesce(p_anonymous, false))
  returning * into v_r;
  perform set_config('app.venue_stats', 'on', true);
  -- Inkremental (ulasan tak bisa diubah), supaya angka seed ikut dihitung.
  update public.venues set
    rating = round(((rating * rating_count + p_value) / (rating_count + 1))::numeric, 1),
    rating_count = rating_count + 1
  where id = v_b.venue_id;
  perform set_config('app.venue_stats', 'off', true);
  return v_r;
end $$;

revoke execute on function public.rate_booking(uuid, integer, text[], text, boolean) from public, anon;
grant execute on function public.rate_booking(uuid, integer, text[], text, boolean) to authenticated;

-- =====================================================================
-- Bantuan: chat pengguna ↔ admin lewat RPC (needs_reply & read_at konsisten)
-- =====================================================================
drop policy support_threads_insert on public.support_threads;
drop policy support_messages_insert on public.support_messages;

-- Pengguna: p_thread_id null = buka thread baru (p_subject wajib/otomatis).
-- Admin: membalas thread yang ada. Mengembalikan id thread.
create function public.send_support_message(
  p_thread_id uuid, p_body text, p_subject text default null
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_admin boolean := (select public.is_admin());
  v_body text := btrim(coalesce(p_body, ''));
  v_t public.support_threads;
begin
  if v_uid is null then raise exception 'forbidden'; end if;
  if v_body = '' then raise exception 'body_required'; end if;
  if p_thread_id is null then
    if v_admin then raise exception 'forbidden'; end if;
    insert into public.support_threads (user_id, subject, needs_reply)
    values (v_uid, left(coalesce(nullif(btrim(coalesce(p_subject, '')), ''), v_body), 150), true)
    returning * into v_t;
  else
    select * into v_t from public.support_threads where id = p_thread_id;
    if not found then raise exception 'not_found'; end if;
    if not v_admin and v_t.user_id <> v_uid then raise exception 'forbidden'; end if;
  end if;

  -- Membalas = lawan bicara sudah membaca pesan sebelumnya.
  update public.support_messages set read_at = now()
  where thread_id = v_t.id and read_at is null and sender_id <> v_uid
    and ((v_admin and sender_id = v_t.user_id) or (not v_admin and sender_id <> v_t.user_id));
  insert into public.support_messages (thread_id, sender_id, body) values (v_t.id, v_uid, v_body);
  update public.support_threads set needs_reply = not v_admin where id = v_t.id;
  return v_t.id;
end $$;

create function public.mark_support_read(p_thread_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_admin boolean := (select public.is_admin());
  v_t public.support_threads;
begin
  select * into v_t from public.support_threads where id = p_thread_id;
  if not found then return; end if;
  if not v_admin and v_t.user_id <> v_uid then raise exception 'forbidden'; end if;
  update public.support_messages set read_at = now()
  where thread_id = p_thread_id and read_at is null
    and ((v_admin and sender_id = v_t.user_id) or (not v_admin and sender_id <> v_t.user_id));
end $$;

revoke execute on function public.send_support_message(uuid, text, text) from public, anon;
revoke execute on function public.mark_support_read(uuid) from public, anon;
grant execute on function public.send_support_message(uuid, text, text) to authenticated;
grant execute on function public.mark_support_read(uuid) to authenticated;

alter publication supabase_realtime add table public.support_threads, public.support_messages;

-- =====================================================================
-- Rekening pencairan mitra: simpan + perbarui pencairan yang belum dibayar
-- =====================================================================

-- =====================================================================
-- Force majeure massal: satu transaksi, semua berhasil atau tak satu pun
-- =====================================================================
create function public.force_majeure_bulk(p_booking_ids uuid[], p_reason text)
returns integer
language plpgsql security definer set search_path = ''
as $$
declare v_id uuid; v_n integer := 0;
begin
  if not (select public.is_admin()) then raise exception 'forbidden'; end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  foreach v_id in array coalesce(p_booking_ids, '{}') loop
    if not exists (select 1 from public.bookings where id = v_id and status = 'paid') then
      raise exception 'invalid_status';
    end if;
    perform public.cancel_booking(v_id, p_reason, null, null, null, true);
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;

revoke execute on function public.force_majeure_bulk(uuid[], text) from public, anon;
grant execute on function public.force_majeure_bulk(uuid[], text) to authenticated;

-- =====================================================================
-- Favorit penyewa
-- =====================================================================
create table public.venue_favorites (
  user_id uuid not null references public.profiles (id) on delete cascade,
  venue_id uuid not null references public.venues (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, venue_id)
);
alter table public.venue_favorites enable row level security;
create policy venue_favorites_own on public.venue_favorites
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Realtime tambahan: antrian verifikasi, tempat, dan organisasi.
alter publication supabase_realtime add table
  public.payments, public.venues, public.organizations, public.ratings;


-- =====================================================================
-- Rekening pencairan hanya lewat set_payout_account (bukan UPDATE langsung)
-- =====================================================================
create function public.protect_profile_bank()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if (select auth.uid()) is null or (select public.is_admin())
     or coalesce(current_setting('app.payout_account', true), '') = 'on' then
    return new;
  end if;
  if new.bank_name is distinct from old.bank_name
     or new.bank_account_number is distinct from old.bank_account_number
     or new.bank_account_name is distinct from old.bank_account_name then
    raise exception 'forbidden';
  end if;
  return new;
end $$;

create trigger profiles_protect_bank before update on public.profiles
  for each row execute function public.protect_profile_bank();

create function public.set_payout_account(
  p_bank text, p_account_number text, p_account_name text
) returns void
language plpgsql security definer set search_path = ''
as $$
declare v_uid uuid := (select auth.uid());
begin
  if not exists (select 1 from public.profiles where id = v_uid and role = 'partner') then
    raise exception 'forbidden';
  end if;
  if btrim(coalesce(p_bank, '')) = '' or length(coalesce(p_account_number, '')) < 8
     or length(btrim(coalesce(p_account_name, ''))) < 3 then
    raise exception 'payout_account_invalid';
  end if;
  perform set_config('app.payout_account', 'on', true);
  update public.profiles set
    bank_name = btrim(p_bank), bank_account_number = p_account_number,
    bank_account_name = btrim(p_account_name)
  where id = v_uid;
  perform set_config('app.payout_account', 'off', true);
  update public.payouts set
    recipient_bank = btrim(p_bank), recipient_account_number = p_account_number,
    recipient_account_name = btrim(p_account_name)
  where partner_id = v_uid and status in ('held', 'ready');
end $$;

revoke execute on function public.set_payout_account(text, text, text) from public, anon;
grant execute on function public.set_payout_account(text, text, text) to authenticated;

-- Jam server, untuk menyelaraskan jam aplikasi (hitung hari/tenggat di klien).
create function public.server_now() returns timestamptz
language sql stable as $$ select now() $$;
grant execute on function public.server_now() to authenticated, anon;

-- =====================================================================
-- Ulasan publik: nama bisa disamarkan penyewa; mitra membalas
-- =====================================================================
-- "Budi Santoso" → "B*** S***". Dipakai server supaya nama asli tak pernah
-- sampai ke klien untuk ulasan anonim.
create function public.mask_name(p_name text)
returns text
language sql immutable set search_path = ''
as $$
  select coalesce(
    (select string_agg(left(w, 1) || '***', ' ' order by n)
     from regexp_split_to_table(btrim(coalesce(p_name, '')), '\s+') with ordinality as t(w, n)
     where w <> ''),
    'Pengguna')
$$;

create function public.venue_reviews(p_venue_id uuid, p_limit integer default 20, p_offset integer default 0)
returns table (
  booking_id uuid, value integer, labels text[], comment text, created_at timestamptz,
  reviewer_name text, anonymous boolean, reply text, replied_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
  select r.booking_id, r.value, r.labels, r.comment, r.created_at,
         case when p.id is null or p.deleted_at is not null then 'Pengguna terhapus'
              when r.anonymous then public.mask_name(p.name)
              else p.name end,
         r.anonymous, r.reply, r.replied_at
  from public.ratings r
  join public.bookings b on b.id = r.booking_id
  left join public.profiles p on p.id = b.renter_id
  where b.venue_id = p_venue_id and r.hidden_at is null
    and exists (select 1 from public.venues v
                where v.id = p_venue_id
                  and ((v.verification = 'verified' and v.archived_at is null)
                       or v.partner_id = (select auth.uid()) or (select public.is_admin())))
  order by r.created_at desc, r.booking_id
  limit least(greatest(coalesce(p_limit, 20), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0)
$$;

-- Mitra membalas (atau mengubah/mengosongkan balasan) ulasan di tempatnya.
create function public.reply_rating(p_booking_id uuid, p_reply text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_venue uuid; v_text text := nullif(btrim(coalesce(p_reply, '')), '');
begin
  select b.venue_id into v_venue
  from public.ratings r join public.bookings b on b.id = r.booking_id
  where r.booking_id = p_booking_id;
  if not found then raise exception 'rating_not_found'; end if;
  if v_venue not in (select public.my_venue_ids()) then raise exception 'forbidden'; end if;
  if v_text is not null and char_length(v_text) > 500 then raise exception 'reply_too_long'; end if;
  update public.ratings
  set reply = v_text, replied_at = case when v_text is null then null else now() end
  where booking_id = p_booking_id;
  if v_text is not null then
    perform public.notify_user(
      (select renter_id from public.bookings where id = p_booking_id), 'review_replied',
      'Pemilik tempat membalas ulasanmu', left(v_text, 140), p_booking_id);
  end if;
end $$;

-- Penyewa mengubah pilihan tampil/samar namanya kapan saja.
create function public.set_rating_anonymous(p_booking_id uuid, p_anonymous boolean)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not exists (select 1 from public.bookings where id = p_booking_id and renter_id = (select auth.uid()))
     or not exists (select 1 from public.ratings where booking_id = p_booking_id) then
    raise exception 'forbidden';
  end if;
  update public.ratings set anonymous = coalesce(p_anonymous, false) where booking_id = p_booking_id;
end $$;

-- Admin menyembunyikan / menampilkan kembali ulasan (mis. setelah dilaporkan mitra).
-- Rata-rata dan jumlah ulasan tempat ikut disesuaikan; data ulasan tidak dihapus.
create function public.hide_rating(p_booking_id uuid, p_hidden boolean, p_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_r public.ratings; v_venue uuid;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_r from public.ratings where booking_id = p_booking_id;
  if not found then raise exception 'rating_not_found'; end if;
  select venue_id into v_venue from public.bookings where id = p_booking_id;
  if p_hidden and btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  if p_hidden = (v_r.hidden_at is not null) then return; end if;
  perform set_config('app.venue_stats', 'on', true);
  if p_hidden then
    update public.venues set
      rating = case when rating_count <= 1 then 0
                    else round(((rating * rating_count - v_r.value) / (rating_count - 1))::numeric, 1) end,
      rating_count = greatest(rating_count - 1, 0)
    where id = v_venue;
  else
    update public.venues set
      rating = round(((rating * rating_count + v_r.value) / (rating_count + 1))::numeric, 1),
      rating_count = rating_count + 1
    where id = v_venue;
  end if;
  perform set_config('app.venue_stats', 'off', true);
  update public.ratings set
    hidden_at = case when p_hidden then now() end,
    hidden_reason = case when p_hidden then btrim(p_reason) end
  where booking_id = p_booking_id;
  perform public.log_admin(case when p_hidden then 'hide_rating' else 'unhide_rating' end,
    'ratings', p_booking_id::text, p_reason);
end $$;

revoke execute on function public.mask_name(text), public.venue_reviews(uuid, integer, integer),
  public.reply_rating(uuid, text), public.set_rating_anonymous(uuid, boolean),
  public.hide_rating(uuid, boolean, text) from public, anon;
grant execute on function public.mask_name(text), public.venue_reviews(uuid, integer, integer),
  public.reply_rating(uuid, text), public.set_rating_anonymous(uuid, boolean),
  public.hide_rating(uuid, boolean, text) to authenticated;
