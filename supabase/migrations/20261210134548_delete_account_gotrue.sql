-- Hapus akun merusak GoTrue: banned_until 'infinity' tak terbaca (500 pada
-- /logout dan /signup) dan identitas email lama masih menunjuk email asli.

create or replace function public.delete_account()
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
  -- GoTrue (Go) tak bisa membaca timestamp 'infinity' (/logout & /signup jadi
  -- 500), jadi blokir sampai tanggal jauh. Identitas email dihapus: bila
  -- tertinggal, signup dengan email lama gagal "Database error finding user".
  update auth.users set banned_until = timestamptz '2999-12-31 00:00:00+00',
    email = 'deleted-' || id::text || '@deleted.invalid', raw_user_meta_data = '{}'
  where id = v_uid;
  delete from auth.identities where user_id = v_uid;
  delete from auth.sessions where user_id = v_uid;
  perform set_config('app.archiving', 'off', true);
end $$;

-- Perbaiki akun yang sudah terhapus.
update auth.users set banned_until = timestamptz '2999-12-31 00:00:00+00'
where banned_until = 'infinity';
delete from auth.identities i using auth.users u
where u.id = i.user_id and u.email like 'deleted-%@deleted.invalid';
