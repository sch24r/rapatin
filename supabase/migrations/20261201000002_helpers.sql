-- =====================================================================
-- 0002 — fungsi bantu: peran, jam operasional, QRIS, notifikasi, log.
-- Padanan Dart: lib/core/policy/business_clock.dart, lib/core/qris/qris_codec.dart
-- =====================================================================

create sequence public.booking_code_seq start 428;

create function public.app_role()
returns public.user_role
language sql stable security definer set search_path = ''
as $$ select role from public.profiles where id = (select auth.uid()) $$;

create function public.is_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$ select coalesce((select public.app_role()) = 'admin', false) $$;

create function public.is_partner_of_venue(p_venue_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.venues v
    where v.id = p_venue_id and v.partner_id = (select auth.uid())
  )
$$;

-- Penyewa boleh melihat kontak kafe hanya bila punya booking lunas di sana.
create function public.renter_may_see_contact(p_venue_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.bookings b
    where b.venue_id = p_venue_id
      and b.renter_id = (select auth.uid())
      and b.paid_at is not null
  )
$$;

revoke execute on all functions in schema public from public, anon;
grant execute on function public.app_role(), public.is_admin(),
  public.is_partner_of_venue(uuid), public.renter_may_see_contact(uuid)
  to authenticated;

-- ---------------------------------------------------------------------
-- Jam operasional (WIB). Setara BusinessHours.addBusinessMinutes di Dart.
-- ---------------------------------------------------------------------
create function public.business_deadline(
  p_open_minute integer,
  p_close_minute integer,
  p_closed_weekdays integer[],
  p_from timestamptz,
  p_minutes integer
) returns timestamptz
language plpgsql immutable set search_path = ''
as $$
declare
  v_local timestamp := p_from at time zone 'Asia/Jakarta';
  v_remaining integer := p_minutes;
  v_day date;
  v_open timestamp;
  v_close timestamp;
  v_start timestamp;
  v_avail integer;
  i integer := 0;
begin
  loop
    v_day := v_local::date;
    if not (extract(isodow from v_day)::integer = any (p_closed_weekdays)) then
      v_open := v_day + make_interval(mins => p_open_minute);
      v_close := v_day + make_interval(mins => p_close_minute);
      v_start := greatest(v_local, v_open);
      if v_start < v_close then
        v_avail := (extract(epoch from (v_close - v_start)) / 60)::integer;
        if v_remaining <= v_avail then
          return (v_start + make_interval(mins => v_remaining)) at time zone 'Asia/Jakarta';
        end if;
        v_remaining := v_remaining - v_avail;
      end if;
    end if;
    v_local := (v_day + 1)::timestamp;
    i := i + 1;
    if i > 400 then raise exception 'no_business_hours'; end if;
  end loop;
end $$;

create function public.venue_deadline(p_venue_id uuid, p_from timestamptz, p_minutes integer)
returns timestamptz
language sql stable set search_path = ''
as $$
  select public.business_deadline(v.open_minute, v.close_minute, v.closed_weekdays, p_from, p_minutes)
  from public.venues v where v.id = p_venue_id
$$;

-- Menit sejak 00.00 WIB.
create function public.local_minute(p_ts timestamptz)
returns integer
language sql immutable set search_path = ''
as $$
  select (extract(hour from (p_ts at time zone 'Asia/Jakarta'))::integer * 60
        + extract(minute from (p_ts at time zone 'Asia/Jakarta'))::integer)
$$;

-- ---------------------------------------------------------------------
-- QRIS (EMVCo TLV). Setara QrisCodec di Dart.
-- ---------------------------------------------------------------------
create function public.qris_crc16(p_data text)
returns text
language plpgsql immutable set search_path = ''
as $$
declare
  v_crc integer := 65535;
  v_bytes bytea := convert_to(p_data, 'UTF8');
  v_byte integer;
  i integer;
  j integer;
begin
  for i in 0 .. length(v_bytes) - 1 loop
    v_byte := get_byte(v_bytes, i);
    v_crc := v_crc # (v_byte << 8);
    for j in 1 .. 8 loop
      if (v_crc & 32768) <> 0 then
        v_crc := ((v_crc << 1) # 4129) & 65535;
      else
        v_crc := (v_crc << 1) & 65535;
      end if;
    end loop;
  end loop;
  return upper(lpad(to_hex(v_crc), 4, '0'));
end $$;

create function public.qris_tlv(p_emv text)
returns table (tag text, value text)
language plpgsql immutable set search_path = ''
as $$
declare
  v_pos integer := 1;
  v_len integer;
begin
  while v_pos <= length(p_emv) loop
    if v_pos + 3 > length(p_emv) then raise exception 'qris_truncated'; end if;
    tag := substr(p_emv, v_pos, 2);
    v_len := substr(p_emv, v_pos + 2, 2)::integer;
    if v_pos + 3 + v_len > length(p_emv) then raise exception 'qris_length'; end if;
    value := substr(p_emv, v_pos + 4, v_len);
    v_pos := v_pos + 4 + v_len;
    return next;
  end loop;
end $$;

-- Mengembalikan pesan galat atau null bila QRIS statis valid.
create function public.qris_validate_static(p_emv text)
returns text
language plpgsql immutable set search_path = ''
as $$
declare
  v_emv text := btrim(replace(replace(coalesce(p_emv, ''), E'\r', ''), E'\n', ''));
  v_last_tag text;
  v_last_value text;
begin
  if v_emv = '' then return 'Teks QRIS kosong.'; end if;
  begin
    perform 1 from public.qris_tlv(v_emv);
  exception when others then
    return 'Format QRIS tidak valid.';
  end;
  if (select value from public.qris_tlv(v_emv) where tag = '00') is distinct from '01' then
    return 'Bukan QR EMV (tag 00 harus 01).';
  end if;
  select t.tag, t.value into v_last_tag, v_last_value
  from (select tag, value, row_number() over () as n from public.qris_tlv(v_emv)) t
  order by t.n desc limit 1;
  if v_last_tag is distinct from '63' or length(v_last_value) <> 4 then
    return 'CRC (tag 63) tidak ditemukan di akhir QRIS.';
  end if;
  if public.qris_crc16(left(v_emv, length(v_emv) - 4)) <> upper(v_last_value) then
    return 'CRC tidak cocok — QRIS rusak atau terpotong.';
  end if;
  if (select value from public.qris_tlv(v_emv) where tag = '01') is distinct from '11' then
    return 'Harus QRIS statis (tag 01 = 11).';
  end if;
  if (select value from public.qris_tlv(v_emv) where tag = '53') is distinct from '360' then
    return 'Mata uang bukan IDR (tag 53 harus 360).';
  end if;
  if (select value from public.qris_tlv(v_emv) where tag = '58') is distinct from 'ID' then
    return 'Negara bukan Indonesia (tag 58 harus ID).';
  end if;
  if coalesce((select value from public.qris_tlv(v_emv) where tag = '59'), '') = '' then
    return 'Nama merchant (tag 59) kosong.';
  end if;
  if exists (select 1 from public.qris_tlv(v_emv) where tag = '54') then
    return 'QRIS statis tidak boleh memuat nominal (tag 54).';
  end if;
  return null;
end $$;

-- ---------------------------------------------------------------------
-- Notifikasi & log (dipanggil dari RPC)
-- ---------------------------------------------------------------------
create function public.notify_user(
  p_recipient uuid,
  p_type public.notification_type,
  p_title text,
  p_body text,
  p_booking uuid default null
) returns void
language sql security definer set search_path = ''
as $$
  insert into public.notifications (recipient_id, type, title, body, booking_id)
  values (p_recipient, p_type, p_title, p_body, p_booking)
  on conflict do nothing
$$;

create function public.log_admin(p_action text, p_table text, p_row text, p_note text default null)
returns void
language sql security definer set search_path = ''
as $$
  insert into public.admin_logs (admin_id, action, table_name, row_id, note)
  values ((select auth.uid()), p_action, p_table, p_row, p_note)
$$;

-- ---------------------------------------------------------------------
-- Ketersediaan slot (dipakai create_booking, reschedule, blokir mitra)
-- ---------------------------------------------------------------------
create function public.slot_taken(
  p_room_id uuid,
  p_starts timestamptz,
  p_ends timestamptz,
  p_except_booking uuid default null
) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.bookings b
    where b.room_id = p_room_id
      and b.id is distinct from p_except_booking
      and b.status in ('awaiting_payment', 'awaiting_verification', 'paid')
      and public.booking_range(b.starts_at, b.ends_at) && public.booking_range(p_starts, p_ends)
  ) or exists (
    select 1 from public.slot_blocks sb
    where sb.room_id = p_room_id
      and (
        (not sb.weekly_repeat and sb.starts_at < p_ends and p_starts < sb.ends_at)
        or (
          sb.weekly_repeat
          and extract(isodow from p_starts at time zone 'Asia/Jakarta')
              = extract(isodow from sb.starts_at at time zone 'Asia/Jakarta')
          and public.local_minute(p_starts) < public.local_minute(sb.ends_at)
          and public.local_minute(sb.starts_at) < public.local_minute(p_ends)
        )
      )
  )
$$;

grant execute on function public.slot_taken(uuid, timestamptz, timestamptz, uuid) to authenticated;
grant execute on function public.business_deadline(integer, integer, integer[], timestamptz, integer),
  public.venue_deadline(uuid, timestamptz, integer),
  public.local_minute(timestamptz),
  public.qris_crc16(text), public.qris_tlv(text), public.qris_validate_static(text),
  public.booking_range(timestamptz, timestamptz)
  to authenticated;
