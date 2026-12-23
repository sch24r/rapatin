-- =====================================================================
-- Kode voucher. Potongan ditanggung Rapatin: `discount` (promo mitra) dan
-- payout tidak berubah. Padanan Dart: lib/domain/voucher.dart.
-- =====================================================================

create table public.vouchers (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9]{3,20}$'),
  kind text not null check (kind in ('amount', 'percent')),
  value integer not null check (value > 0),
  max_discount integer check (max_discount > 0),
  new_users_only boolean not null default false,
  active boolean not null default true,
  starts_at timestamptz,
  ends_at timestamptz,
  use_within_days integer check (use_within_days > 0),
  min_spend integer check (min_spend > 0),
  quota integer check (quota > 0),
  created_at timestamptz not null default now(),
  check (kind = 'amount' or (value <= 99 and max_discount is not null)),
  check ((starts_at is null) = (ends_at is null)),
  check (ends_at > starts_at),
  check (use_within_days is null or ends_at is null
         or use_within_days <= floor(extract(epoch from (ends_at - starts_at)) / 86400))
);

-- Satu klaim per pengguna per kode.
create table public.voucher_claims (
  voucher_id uuid not null references public.vouchers (id),
  user_id uuid not null references public.profiles (id) on delete cascade,
  claimed_at timestamptz not null default now(),
  primary key (voucher_id, user_id)
);
create index voucher_claims_user_idx on public.voucher_claims (user_id);

alter table public.bookings
  add column voucher_id uuid references public.vouchers (id),
  add column voucher_discount integer not null default 0 check (voucher_discount >= 0);

-- Sekali pakai: paling banyak satu booking "hidup" per penyewa per voucher.
-- Gagal sebelum lunas (ditolak/kedaluwarsa/batal) melepas voucher.
create unique index bookings_voucher_once_idx on public.bookings (renter_id, voucher_id)
  where voucher_id is not null
    and not (status in ('rejected', 'expired') or (status = 'cancelled' and paid_at is null));

-- Kode unik dibedakan menurut nominal dasar sesudah voucher.
drop index public.bookings_unique_code_idx;
create unique index bookings_unique_code_idx on public.bookings (
  (room_fee + min_order_total - discount - voucher_discount + service_fee), unique_code
) where unique_code > 0 and status in ('awaiting_payment', 'awaiting_verification');

alter table public.vouchers enable row level security;
alter table public.voucher_claims enable row level security;
-- Tulis hanya lewat RPC. Penyewa hanya melihat voucher yang sudah diklaimnya,
-- jadi kode lain tidak bisa diintip.
create policy voucher_claims_select on public.voucher_claims for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy vouchers_select on public.vouchers for select to authenticated
  using ((select public.is_admin()) or exists (
    select 1 from public.voucher_claims c
    where c.voucher_id = vouchers.id and c.user_id = (select auth.uid())));
revoke all on public.vouchers, public.voucher_claims from anon;
revoke insert, update, delete on public.vouchers, public.voucher_claims from authenticated;
grant select on public.vouchers, public.voucher_claims to authenticated;

-- Galat bila [p_uid] tidak boleh memakai/mengklaim voucher ini sekarang.
create function public._voucher_check(v public.vouchers, p_uid uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not v.active then raise exception 'voucher_inactive'; end if;
  if v.starts_at > now() then raise exception 'voucher_not_started'; end if;
  if v.ends_at <= now() then raise exception 'voucher_expired'; end if;
  -- Pengguna baru = belum pernah punya acara yang sampai selesai.
  if v.new_users_only and exists (
    select 1 from public.bookings where renter_id = p_uid and status = 'completed'
  ) then raise exception 'voucher_new_users_only'; end if;
end $$;

create function public.claim_voucher(p_code text)
returns public.voucher_claims
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_v public.vouchers;
  v_row public.voucher_claims;
begin
  if (select public.app_role()) is distinct from 'renter' then raise exception 'forbidden'; end if;
  -- Baris voucher dikunci supaya kuota tak terlampaui oleh klaim serentak.
  select * into v_v from public.vouchers where code = upper(btrim(p_code)) for update;
  if not found then raise exception 'voucher_not_found'; end if;
  perform public._voucher_check(v_v, v_uid);
  if exists (select 1 from public.voucher_claims where voucher_id = v_v.id and user_id = v_uid) then
    raise exception 'voucher_claimed';
  end if;
  if (select count(*) from public.voucher_claims where voucher_id = v_v.id) >= v_v.quota then
    raise exception 'voucher_quota_full';
  end if;
  insert into public.voucher_claims (voucher_id, user_id) values (v_v.id, v_uid)
    on conflict do nothing returning * into v_row;
  if v_row.voucher_id is null then raise exception 'voucher_claimed'; end if;
  return v_row;
end $$;

-- create_booking + pasang voucher dalam satu transaksi (galat = semua batal).
create function public.create_booking_with_voucher(
  p_voucher_id uuid,
  p_organization_id uuid,
  p_room_id uuid,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_guest_count integer,
  p_event_name text,
  p_notes text default null,
  p_accepted_rules boolean default false
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_b public.bookings;
  v_v public.vouchers;
  v_claimed timestamptz;
  v_gross integer;
  v_cut integer;
begin
  v_b := public.create_booking(p_organization_id, p_room_id, p_starts_at, p_ends_at,
    p_guest_count, p_event_name, p_notes, p_accepted_rules);

  select claimed_at into v_claimed from public.voucher_claims
    where voucher_id = p_voucher_id and user_id = v_uid for update;
  if not found then raise exception 'voucher_not_found'; end if;
  select * into v_v from public.vouchers where id = p_voucher_id;
  perform public._voucher_check(v_v, v_uid);
  if v_claimed + make_interval(hours => v_v.use_within_days * 24) <= now() then
    raise exception 'voucher_expired';
  end if;
  if v_b.discount > 0 then raise exception 'voucher_promo_conflict'; end if;
  if exists (
    select 1 from public.bookings o where o.renter_id = v_uid and o.voucher_id = v_v.id
      and not (o.status in ('rejected', 'expired') or (o.status = 'cancelled' and o.paid_at is null))
  ) then raise exception 'voucher_used'; end if;

  v_gross := v_b.room_fee + v_b.min_order_total;
  if v_gross < v_v.min_spend then raise exception 'voucher_min_spend'; end if;
  v_cut := case when v_v.kind = 'amount' then v_v.value
    else least(round(v_gross * v_v.value / 100.0)::integer, v_v.max_discount) end;
  if v_cut <= 0 then raise exception 'voucher_no_discount'; end if;
  -- 1000 = BookingPolicy.minAfterVoucher (di atas kode unik maks 999).
  if v_gross - v_cut < 1000 then raise exception 'voucher_too_large'; end if;

  update public.bookings set voucher_id = v_v.id, voucher_discount = v_cut,
    total_amount = total_amount - v_cut
  where id = v_b.id returning * into v_b;
  return v_b;
end $$;

create or replace function public.respond_booking(
  p_booking_id uuid,
  p_accept boolean,
  p_reason public.reject_reason default null
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_b public.bookings;
  v_base integer;
  v_code integer;
  v_same_day boolean;
  v_deadline timestamptz;
  v_set public.platform_settings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_b.status <> 'pending_confirmation' then raise exception 'invalid_status'; end if;
  if now() > v_b.response_deadline then raise exception 'response_expired'; end if;
  select * into v_set from public.platform_settings;

  if not p_accept then
    if p_reason is null then raise exception 'reason_required'; end if;
    update public.bookings set status = 'rejected', reject_reason = p_reason
      where id = v_b.id returning * into v_b;
    perform public.notify_user(v_b.renter_id, 'booking_rejected', 'Booking ' || v_b.code || ' ditolak',
      'Kamu bisa memilih jadwal atau tempat lain.', v_b.id);
    return v_b;
  end if;

  if public.slot_taken(v_b.room_id, v_b.starts_at, v_b.ends_at, v_b.id) then raise exception 'slot_taken'; end if;

  -- Kode unik 1–999 yang belum dipakai untuk nominal dasar yang sama.
  v_base := v_b.room_fee + v_b.min_order_total - v_b.discount - v_b.voucher_discount + v_b.service_fee;
  select c into v_code
  from generate_series(1, 999) c
  where not exists (
    select 1 from public.bookings o
    where o.id <> v_b.id
      and o.status in ('awaiting_payment', 'awaiting_verification')
      and (o.room_fee + o.min_order_total - o.discount - o.voucher_discount + o.service_fee) = v_base
      and o.unique_code = c
  )
  order by ((c - 1 - abs(hashtext(v_b.code)) % 999) % 999 + 999) % 999
  limit 1;
  if v_code is null then raise exception 'unique_code_exhausted'; end if;

  v_same_day := (v_b.starts_at at time zone 'Asia/Jakarta')::date = (v_b.created_at at time zone 'Asia/Jakarta')::date;
  v_deadline := least(
    now() + make_interval(mins => case when v_same_day then v_set.payment_window_same_day_minutes
                                       else v_set.payment_window_minutes end),
    v_b.starts_at
  );

  update public.bookings set
    status = 'awaiting_payment', accepted_at = now(), unique_code = v_code,
    total_amount = v_base - v_code, payment_deadline = v_deadline
  where id = v_b.id returning * into v_b;

  perform public.notify_user(v_b.renter_id, 'booking_accepted', 'Booking ' || v_b.code || ' diterima',
    'Bayar sebelum batas waktu agar slot tidak dilepas.', v_b.id);
  return v_b;
end $$;

-- Dengan voucher, bagian mitra bisa lebih besar dari uang penyewa: refund
-- sebagian tidak boleh melebihi yang benar-benar dibayar.
create function public.guard_partial_refund()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.outcome = 'partial_refund'
     and new.partial_refund_amount > (select paid_amount from public.bookings where id = new.booking_id) then
    raise exception 'invalid_amount';
  end if;
  return new;
end $$;
create trigger disputes_guard_partial_refund before update on public.disputes
  for each row execute function public.guard_partial_refund();

create function public.save_voucher(
  p_id uuid,
  p_code text,
  p_kind text,
  p_value integer,
  p_max_discount integer,
  p_new_users_only boolean,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_use_within_days integer,
  p_min_spend integer,
  p_quota integer
) returns public.vouchers
language plpgsql security definer set search_path = ''
as $$
declare v_row public.vouchers;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  begin
    if p_id is null then
      insert into public.vouchers (code, kind, value, max_discount, new_users_only, starts_at, ends_at, use_within_days, min_spend, quota)
      values (upper(btrim(p_code)), p_kind, p_value, case when p_kind = 'percent' then p_max_discount end,
              p_new_users_only, p_starts_at, p_ends_at, p_use_within_days, p_min_spend, p_quota)
      returning * into v_row;
    else
      -- Kode tidak bisa diubah: sudah mungkin tersebar.
      update public.vouchers set kind = p_kind, value = p_value,
        max_discount = case when p_kind = 'percent' then p_max_discount end,
        new_users_only = p_new_users_only, starts_at = p_starts_at, ends_at = p_ends_at,
        use_within_days = p_use_within_days, min_spend = p_min_spend, quota = p_quota
      where id = p_id returning * into v_row;
      if not found then raise exception 'voucher_not_found'; end if;
    end if;
  exception
    when unique_violation then raise exception 'voucher_code_taken';
    when check_violation or not_null_violation then raise exception 'voucher_invalid';
  end;
  perform public.log_admin('save_voucher', 'vouchers', v_row.id::text, v_row.code);
  return v_row;
end $$;

create function public.set_voucher_active(p_id uuid, p_active boolean)
returns public.vouchers
language plpgsql security definer set search_path = ''
as $$
declare v_row public.vouchers;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.vouchers set active = p_active where id = p_id returning * into v_row;
  if not found then raise exception 'voucher_not_found'; end if;
  perform public.log_admin(case when p_active then 'enable_voucher' else 'disable_voucher' end,
    'vouchers', v_row.id::text, v_row.code);
  return v_row;
end $$;

revoke execute on function public._voucher_check(public.vouchers, uuid), public.guard_partial_refund()
  from public, anon, authenticated;
revoke execute on function public.claim_voucher(text),
  public.create_booking_with_voucher(uuid, uuid, uuid, timestamptz, timestamptz, integer, text, text, boolean),
  public.save_voucher(uuid, text, text, integer, integer, boolean, timestamptz, timestamptz, integer, integer, integer),
  public.set_voucher_active(uuid, boolean)
  from public, anon;
grant execute on function public.claim_voucher(text),
  public.create_booking_with_voucher(uuid, uuid, uuid, timestamptz, timestamptz, integer, text, text, boolean),
  public.save_voucher(uuid, text, text, integer, integer, boolean, timestamptz, timestamptz, integer, integer, integer),
  public.set_voucher_active(uuid, boolean)
  to authenticated;
