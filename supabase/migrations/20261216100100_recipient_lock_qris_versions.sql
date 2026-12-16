-- =====================================================================
-- Rekening & QRIS dikunci per transaksi.
--   * Rekening pencairan mitra: dikunci saat payout dibuat; ganti rekening hanya
--     berlaku untuk booking berikutnya (tidak lagi menimpa payout held/ready).
--   * Rekening kosong dicegah di awal (booking, verifikasi tempat, payout).
--   * Ganti rugi: rekening mitra dikunci saat keputusan `damages`.
--   * Refund: rekening diisi sekali.
--   * Koreksi rekening hanya oleh admin, dengan bukti thread Bantuan.
--   * QRIS: versi dikunci per booking dan per ganti rugi; QRIS baru hanya untuk
--     transaksi berikutnya. Admin bisa memindahkan/membatalkan transaksi lama.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Versi QRIS
-- ---------------------------------------------------------------------
create table public.qris_versions (
  id uuid primary key default gen_random_uuid(),
  qris_emv text not null,
  merchant_name text,
  nmid text,
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now()
);
alter table public.qris_versions enable row level security;
create policy qris_versions_admin_read on public.qris_versions
  for select to authenticated using ((select public.is_admin()));
grant select on public.qris_versions to authenticated;

alter table public.payment_settings add column qris_version_id uuid references public.qris_versions (id);
alter table public.bookings add column qris_version_id uuid references public.qris_versions (id);
alter table public.payments add column qris_version_id uuid references public.qris_versions (id);
alter table public.disputes
  add column damages_qris_version_id uuid references public.qris_versions (id),
  add column damages_recipient_bank varchar(100),
  add column damages_recipient_account_number varchar(50),
  add column damages_recipient_account_name varchar(150);

-- Data lama: QRIS aktif sekarang menjadi versi pertama dan dipakai transaksi
-- yang masih berjalan.
do $$
declare v_id uuid;
begin
  if exists (select 1 from public.payment_settings where qris_emv is not null) then
    insert into public.qris_versions (qris_emv, merchant_name, nmid)
      select qris_emv, merchant_name, nmid from public.payment_settings where qris_emv is not null
      returning id into v_id;
    update public.payment_settings set qris_version_id = v_id where id;
    update public.bookings set qris_version_id = v_id
      where status in ('pending_confirmation', 'awaiting_payment', 'awaiting_verification', 'partially_paid');
    update public.disputes set damages_qris_version_id = v_id
      where damages_amount is not null and damages_paid < damages_amount and damages_waived_at is null;
  end if;
  -- Rekening ganti rugi lama = rekening mitra sekarang.
  update public.disputes d set
    damages_recipient_bank = p.bank_name,
    damages_recipient_account_number = p.bank_account_number,
    damages_recipient_account_name = p.bank_account_name
  from public.bookings b
  join public.venues v on v.id = b.venue_id
  join public.profiles p on p.id = v.partner_id
  where b.id = d.booking_id and d.damages_amount is not null;
end $$;

create or replace function public.set_qris(p_emv text)
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare
  v_emv text := btrim(replace(replace(coalesce(p_emv, ''), E'\r', ''), E'\n', ''));
  v_err text;
  v_nmid text;
  v_merchant text;
  v_ver uuid;
  v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  v_err := public.qris_validate_static(v_emv);
  if v_err is not null then raise exception 'invalid_qris: %', v_err; end if;
  -- NMID: sub-tag 02 berawalan ID di template merchant (tag 26–51).
  select (select s.value from public.qris_tlv(t.value) s where s.tag = '02' and s.value like 'ID%' limit 1)
    into v_nmid
  from public.qris_tlv(v_emv) t
  where t.tag::integer between 26 and 51 and t.value ~ '^\d{2}\d{2}'
  limit 1;
  v_merchant := (select value from public.qris_tlv(v_emv) where tag = '59');
  -- QRIS yang sama (merchant yang sama) memakai ulang versinya, bukan membuat yang baru.
  select qv.id into v_ver from public.qris_versions qv
    where qv.qris_emv = v_emv order by qv.created_at desc limit 1;
  if v_ver is null then
    insert into public.qris_versions (qris_emv, merchant_name, nmid, created_by)
      values (v_emv, v_merchant, v_nmid, (select auth.uid())) returning id into v_ver;
  end if;
  update public.payment_settings set
    qris_emv = v_emv, merchant_name = v_merchant, nmid = v_nmid, qris_version_id = v_ver,
    updated_by = (select auth.uid()), updated_at = now()
  where id
  returning * into v_row;
  perform public.log_admin('set_qris', 'payment_settings', 'singleton');
  return v_row;
end $$;

create or replace function public.clear_qris()
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  -- Booking yang sudah berjalan tetap memakai versinya; hanya booking baru yang terblokir.
  update public.payment_settings set qris_emv = null, merchant_name = null, nmid = null,
    qris_version_id = null, updated_by = (select auth.uid()), updated_at = now()
  where id
  returning * into v_row;
  perform public.log_admin('clear_qris', 'payment_settings', 'singleton');
  return v_row;
end $$;

-- ---------------------------------------------------------------------
-- 2. Snapshot lewat trigger (tanpa menulis ulang RPC booking yang besar)
-- ---------------------------------------------------------------------
-- Booking baru: kunci versi QRIS aktif; tolak bila mitra belum punya rekening.
create function public.bookings_lock_on_insert()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.venues v join public.profiles p on p.id = v.partner_id
    where v.id = new.venue_id
      and btrim(coalesce(p.bank_name, '')) <> ''
      and length(coalesce(p.bank_account_number, '')) >= 8
      and btrim(coalesce(p.bank_account_name, '')) <> ''
  ) then
    raise exception 'partner_no_account';
  end if;
  new.qris_version_id := (select qris_version_id from public.payment_settings);
  return new;
end $$;
create trigger bookings_lock_on_insert before insert on public.bookings
  for each row execute function public.bookings_lock_on_insert();

-- Bukti bayar: tercatat untuk QRIS yang dipakai transaksinya.
create function public.payments_lock_qris()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  new.qris_version_id := coalesce(
    (select d.damages_qris_version_id from public.disputes d where d.id = new.dispute_id),
    (select b.qris_version_id from public.bookings b where b.id = new.booking_id)
  );
  return new;
end $$;
create trigger payments_lock_qris before insert on public.payments
  for each row execute function public.payments_lock_qris();

-- Keputusan `damages`: kunci versi QRIS dan rekening mitra penerima.
create function public.disputes_lock_damages()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare p public.profiles; v_first boolean;
begin
  if tg_op = 'INSERT' then v_first := true; else v_first := old.damages_amount is null; end if;
  if v_first and new.damages_amount is not null then
    select pr.* into p from public.bookings b
      join public.venues v on v.id = b.venue_id
      join public.profiles pr on pr.id = v.partner_id
      where b.id = new.booking_id;
    if p.id is null or btrim(coalesce(p.bank_name, '')) = ''
       or length(coalesce(p.bank_account_number, '')) < 8
       or btrim(coalesce(p.bank_account_name, '')) = '' then
      raise exception 'partner_no_account';
    end if;
    new.damages_recipient_bank := p.bank_name;
    new.damages_recipient_account_number := p.bank_account_number;
    new.damages_recipient_account_name := p.bank_account_name;
    new.damages_qris_version_id := (select qris_version_id from public.payment_settings);
  end if;
  return new;
end $$;
create trigger disputes_lock_damages before insert or update on public.disputes
  for each row execute function public.disputes_lock_damages();

-- Payout tidak boleh lahir tanpa rekening tujuan.
create function public.payouts_require_recipient()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if btrim(coalesce(new.recipient_account_number, '')) = '' then raise exception 'partner_no_account'; end if;
  return new;
end $$;
create trigger payouts_require_recipient before insert on public.payouts
  for each row execute function public.payouts_require_recipient();

revoke execute on function public.bookings_lock_on_insert(), public.payments_lock_qris(),
  public.disputes_lock_damages(), public.payouts_require_recipient() from public, anon, authenticated;

comment on column public.payouts.recipient_bank is
  'Rekening mitra, dikunci saat payout dibuat. Hanya admin_correct_recipient yang boleh mengubahnya.';

-- ---------------------------------------------------------------------
-- 3. Baca QRIS milik transaksi (bukan QRIS global)
-- ---------------------------------------------------------------------
create function public.get_booking_qris(p_booking_id uuid)
returns table (qris_emv text, merchant_name text, nmid text)
language plpgsql stable security definer set search_path = ''
as $$
declare v_b public.bookings;
begin
  select * into v_b from public.bookings where id = p_booking_id;
  if not found or (v_b.renter_id <> (select auth.uid()) and not public.is_admin()) then
    raise exception 'forbidden';
  end if;
  return query
    select q.qris_emv, q.merchant_name, q.nmid from public.qris_versions q where q.id = v_b.qris_version_id
    union all
    -- Data lama tanpa versi: pakai QRIS aktif.
    select s.qris_emv, s.merchant_name, s.nmid from public.payment_settings s
      where v_b.qris_version_id is null and s.qris_emv is not null
    limit 1;
end $$;

create function public.get_damages_qris(p_dispute_id uuid)
returns table (qris_emv text, merchant_name text, nmid text)
language plpgsql stable security definer set search_path = ''
as $$
declare v_d public.disputes; v_renter uuid;
begin
  select * into v_d from public.disputes where id = p_dispute_id;
  if not found then raise exception 'not_found'; end if;
  select renter_id into v_renter from public.bookings where id = v_d.booking_id;
  if v_renter <> (select auth.uid()) and not public.is_admin() then raise exception 'forbidden'; end if;
  return query
    select q.qris_emv, q.merchant_name, q.nmid from public.qris_versions q where q.id = v_d.damages_qris_version_id
    union all
    select s.qris_emv, s.merchant_name, s.nmid from public.payment_settings s
      where v_d.damages_qris_version_id is null and s.qris_emv is not null
    limit 1;
end $$;

-- ---------------------------------------------------------------------
-- 4. Aksi admin QRIS: pindahkan / batalkan (satuan dan massal)
-- ---------------------------------------------------------------------
-- Pindahkan satu booking ke QRIS aktif. Booking yang buktinya sedang diperiksa
-- tidak dipindah: admin harus menerima/menolak bukti itu dulu. Booking yang
-- menunggu respons mitra ikut, karena pembayarannya baru terjadi sesudah diterima.
create function public.move_booking_qris(p_booking_id uuid, p_reason text)
returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare v_b public.bookings; v_cur uuid;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  v_cur := (select qris_version_id from public.payment_settings);
  if v_cur is null then raise exception 'qris_unavailable'; end if;
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if v_b.status not in ('pending_confirmation', 'awaiting_payment', 'partially_paid') then raise exception 'invalid_status'; end if;
  if v_b.qris_version_id is not distinct from v_cur then raise exception 'already_processed'; end if;
  update public.bookings set qris_version_id = v_cur where id = v_b.id returning * into v_b;
  perform public.log_admin('move_booking_qris', 'bookings', v_b.id::text, btrim(p_reason));
  perform public.notify_user(v_b.renter_id, 'qris_changed', 'QRIS pembayaran ' || v_b.code || ' berubah',
    'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ' || btrim(p_reason), v_b.id);
  return v_b;
end $$;

create function public.move_damages_qris(p_dispute_id uuid, p_reason text)
returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_cur uuid; v_b public.bookings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  v_cur := (select qris_version_id from public.payment_settings);
  if v_cur is null then raise exception 'qris_unavailable'; end if;
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_d.damages_amount is null or v_d.damages_paid >= v_d.damages_amount or v_d.damages_waived_at is not null then
    raise exception 'invalid_status';
  end if;
  if v_d.damages_qris_version_id is not distinct from v_cur then raise exception 'already_processed'; end if;
  update public.disputes set damages_qris_version_id = v_cur where id = v_d.id returning * into v_d;
  select * into v_b from public.bookings where id = v_d.booking_id;
  perform public.log_admin('move_damages_qris', 'disputes', v_d.id::text, btrim(p_reason));
  perform public.notify_user(v_b.renter_id, 'qris_changed', 'QRIS ganti rugi ' || v_b.code || ' berubah',
    'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ' || btrim(p_reason), v_b.id);
  return v_d;
end $$;

-- Massal: semua transaksi berjalan yang memakai versi lama p_version_id.
create function public.move_qris_bulk(p_version_id uuid, p_reason text)
returns integer
language plpgsql security definer set search_path = ''
as $$
declare v_cur uuid; v_n integer := 0; v_b public.bookings; v_d public.disputes; v_rb public.bookings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  v_cur := (select qris_version_id from public.payment_settings);
  if v_cur is null then raise exception 'qris_unavailable'; end if;
  if p_version_id is not distinct from v_cur then raise exception 'already_processed'; end if;
  for v_b in select * from public.bookings
      where qris_version_id = p_version_id and status in ('pending_confirmation', 'awaiting_payment', 'partially_paid') for update loop
    update public.bookings set qris_version_id = v_cur where id = v_b.id;
    perform public.notify_user(v_b.renter_id, 'qris_changed', 'QRIS pembayaran ' || v_b.code || ' berubah',
      'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ' || btrim(p_reason), v_b.id);
    v_n := v_n + 1;
  end loop;
  for v_d in select * from public.disputes
      where damages_qris_version_id = p_version_id and damages_amount is not null
        and damages_paid < damages_amount and damages_waived_at is null for update loop
    update public.disputes set damages_qris_version_id = v_cur where id = v_d.id;
    select * into v_rb from public.bookings where id = v_d.booking_id;
    perform public.notify_user(v_rb.renter_id, 'qris_changed', 'QRIS ganti rugi ' || v_rb.code || ' berubah',
      'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ' || btrim(p_reason), v_rb.id);
    v_n := v_n + 1;
  end loop;
  perform public.log_admin('move_qris_bulk', 'qris_versions', p_version_id::text, btrim(p_reason) || ' (' || v_n || ')');
  return v_n;
end $$;

-- Massal: batalkan booking yang belum ada uang masuk dan memakai versi lama.
-- Booking yang sudah ada uang/bukti dilewati (butuh refund: tombol batal biasa).
create function public.cancel_bookings_by_qris(p_version_id uuid, p_reason text)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare v_id uuid; v_cancelled integer := 0; v_skipped integer;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  for v_id in select id from public.bookings
      where qris_version_id = p_version_id and status in ('pending_confirmation', 'awaiting_payment') and paid_amount = 0 loop
    perform public.cancel_booking(v_id, btrim(p_reason));
    v_cancelled := v_cancelled + 1;
  end loop;
  select count(*) into v_skipped from public.bookings
    where qris_version_id = p_version_id and status in ('awaiting_verification', 'partially_paid');
  perform public.log_admin('cancel_bookings_by_qris', 'qris_versions', p_version_id::text,
    btrim(p_reason) || ' (' || v_cancelled || ' dibatalkan, ' || v_skipped || ' dilewati)');
  return jsonb_build_object('cancelled', v_cancelled, 'skipped', v_skipped);
end $$;

-- ---------------------------------------------------------------------
-- 5. Rekening pencairan: tidak lagi menimpa payout yang sudah ada
-- ---------------------------------------------------------------------
create or replace function public.set_payout_account(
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
  -- Payout yang sudah ada tetap memakai rekening saat booking lunas; rekening
  -- baru berlaku untuk booking berikutnya. Koreksi hanya lewat admin_correct_recipient.
  perform public.notify_user(v_uid, 'recipient_corrected', 'Rekening pencairan diganti',
    'Rekening baru ' || btrim(p_bank) || ' ****' || right(p_account_number, 4)
    || ' berlaku untuk booking berikutnya. Pencairan yang sudah berjalan tetap ke rekening lama.');
end $$;

create or replace function public.verify_venue(p_venue_id uuid, p_approve boolean, p_note text default null)
returns public.venues
language plpgsql security definer set search_path = ''
as $$
declare v_v public.venues;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_v from public.venues where id = p_venue_id for update;
  if not found then raise exception 'venue_not_found'; end if;
  if v_v.verification <> 'pending' then raise exception 'already_processed'; end if;
  if not p_approve and btrim(coalesce(p_note, '')) = '' then raise exception 'reason_required'; end if;
  if p_approve and not exists (
    select 1 from public.profiles p where p.id = v_v.partner_id
      and btrim(coalesce(p.bank_name, '')) <> '' and length(coalesce(p.bank_account_number, '')) >= 8
      and btrim(coalesce(p.bank_account_name, '')) <> ''
  ) then
    raise exception 'partner_no_account';
  end if;
  update public.venues set verification = case when p_approve then 'verified' else 'rejected' end::public.verification_status,
    verification_note = p_note, verified_by = (select auth.uid()), verified_at = now()
  where id = v_v.id returning * into v_v;
  perform public.log_admin('verify_venue', 'venues', v_v.id::text, p_note);
  perform public.notify_user(v_v.partner_id,
    case when p_approve then 'venue_approved' else 'venue_rejected' end::public.notification_type,
    case when p_approve then 'Tempat disetujui' else 'Tempat ditolak' end,
    case when p_approve then v_v.name || ' sudah tayang.' else coalesce(p_note, '') end);
  return v_v;
end $$;

-- ---------------------------------------------------------------------
-- 6. Rekening refund: sekali isi
-- ---------------------------------------------------------------------
create or replace function public.submit_refund_account(
  p_booking_id uuid, p_bank text, p_account_number text, p_account_name text
) returns public.cancellations
language plpgsql security definer set search_path = ''
as $$
declare v_c public.cancellations;
begin
  if not exists (select 1 from public.bookings where id = p_booking_id and renter_id = (select auth.uid())) then
    raise exception 'forbidden';
  end if;
  select * into v_c from public.cancellations where booking_id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_c.status = 'done' then raise exception 'invalid_status'; end if;
  if coalesce(v_c.refund_account_number, '') <> '' then raise exception 'refund_account_locked'; end if;
  if coalesce(p_bank, '') = '' or length(coalesce(p_account_number, '')) < 8
     or length(btrim(coalesce(p_account_name, ''))) < 3 then
    raise exception 'refund_account_required';
  end if;
  update public.cancellations set refund_bank = p_bank, refund_account_number = p_account_number,
    refund_account_name = btrim(p_account_name) where id = v_c.id returning * into v_c;
  return v_c;
end $$;

-- ---------------------------------------------------------------------
-- 7. Koreksi rekening oleh admin, wajib bukti thread Bantuan milik pemilik
-- ---------------------------------------------------------------------
create table public.recipient_corrections (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('payout', 'refund', 'damages')),
  item_id uuid not null,
  booking_id uuid not null references public.bookings (id) on delete cascade,
  owner_id uuid not null references public.profiles (id),
  thread_id uuid not null references public.support_threads (id),
  last_message_id uuid not null references public.support_messages (id),
  old_bank text, old_account_number text, old_account_name text,
  new_bank text not null, new_account_number text not null, new_account_name text not null,
  reason text not null,
  admin_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now()
);
create index recipient_corrections_item_idx on public.recipient_corrections (kind, item_id);
alter table public.recipient_corrections enable row level security;
create policy recipient_corrections_admin_read on public.recipient_corrections
  for select to authenticated using ((select public.is_admin()));
grant select on public.recipient_corrections to authenticated;

create function public.admin_correct_recipient(
  p_kind text, p_item_id uuid, p_thread_id uuid,
  p_bank text, p_account_number text, p_account_name text, p_reason text
) returns public.recipient_corrections
language plpgsql security definer set search_path = ''
as $$
declare
  v_owner uuid; v_since timestamptz; v_booking uuid; v_code text;
  v_ob text; v_on text; v_oa text; v_last uuid; v_row public.recipient_corrections;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if btrim(coalesce(p_bank, '')) = '' or length(coalesce(p_account_number, '')) < 8
     or length(btrim(coalesce(p_account_name, ''))) < 3 then
    raise exception 'recipient_account_invalid';
  end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;

  if p_kind = 'payout' then
    select p.partner_id, coalesce(b.paid_at, b.created_at), p.booking_id, b.code,
           p.recipient_bank, p.recipient_account_number, p.recipient_account_name
      into v_owner, v_since, v_booking, v_code, v_ob, v_on, v_oa
      from public.payouts p join public.bookings b on b.id = p.booking_id
      where p.id = p_item_id and p.status in ('held', 'ready') for update of p;
    if not found then raise exception 'invalid_status'; end if;
    update public.payouts set recipient_bank = btrim(p_bank), recipient_account_number = p_account_number,
      recipient_account_name = btrim(p_account_name) where id = p_item_id;
  elsif p_kind = 'refund' then
    select b.renter_id, c.requested_at, c.booking_id, b.code,
           c.refund_bank, c.refund_account_number, c.refund_account_name
      into v_owner, v_since, v_booking, v_code, v_ob, v_on, v_oa
      from public.cancellations c join public.bookings b on b.id = c.booking_id
      where c.id = p_item_id and c.status = 'processing' for update of c;
    if not found then raise exception 'invalid_status'; end if;
    update public.cancellations set refund_bank = btrim(p_bank), refund_account_number = p_account_number,
      refund_account_name = btrim(p_account_name) where id = p_item_id;
  elsif p_kind = 'damages' then
    select v.partner_id, coalesce(d.resolved_at, d.opened_at), d.booking_id, b.code,
           d.damages_recipient_bank, d.damages_recipient_account_number, d.damages_recipient_account_name
      into v_owner, v_since, v_booking, v_code, v_ob, v_on, v_oa
      from public.disputes d join public.bookings b on b.id = d.booking_id
      join public.venues v on v.id = b.venue_id
      where d.id = p_item_id and d.damages_amount is not null and d.damages_forwarded_at is null for update of d;
    if not found then raise exception 'invalid_status'; end if;
    update public.disputes set damages_recipient_bank = btrim(p_bank),
      damages_recipient_account_number = p_account_number,
      damages_recipient_account_name = btrim(p_account_name) where id = p_item_id;
  else
    raise exception 'invalid_kind';
  end if;

  -- Bukti: dialog Bantuan milik pemilik, berisi pesan pemilik sesudah item dibuat.
  if p_thread_id is null
     or not exists (select 1 from public.support_threads t where t.id = p_thread_id and t.user_id = v_owner)
     or not exists (select 1 from public.support_messages m
                    where m.thread_id = p_thread_id and m.sender_id = v_owner and m.created_at > v_since) then
    raise exception 'correction_evidence_required';
  end if;
  select m.id into v_last from public.support_messages m
    where m.thread_id = p_thread_id order by m.created_at desc, m.id desc limit 1;

  insert into public.recipient_corrections (
    kind, item_id, booking_id, owner_id, thread_id, last_message_id,
    old_bank, old_account_number, old_account_name,
    new_bank, new_account_number, new_account_name, reason, admin_id
  ) values (
    p_kind, p_item_id, v_booking, v_owner, p_thread_id, v_last,
    v_ob, v_on, v_oa, btrim(p_bank), p_account_number, btrim(p_account_name),
    btrim(p_reason), (select auth.uid())
  ) returning * into v_row;
  perform public.log_admin('correct_recipient', 'recipient_corrections', v_row.id::text,
    p_kind || ' ' || v_code || ': ' || btrim(p_reason));
  perform public.notify_user(v_owner, 'recipient_corrected', 'Rekening ' || v_code || ' dikoreksi admin',
    'Rekening tujuan diubah ke ' || btrim(p_bank) || ' ****' || right(p_account_number, 4)
    || '. Alasan: ' || btrim(p_reason) || '. Bukan kamu yang meminta? Hubungi Bantuan segera.', v_booking);
  return v_row;
end $$;

revoke execute on function
  public.get_booking_qris(uuid), public.get_damages_qris(uuid),
  public.move_booking_qris(uuid, text), public.move_damages_qris(uuid, text),
  public.move_qris_bulk(uuid, text), public.cancel_bookings_by_qris(uuid, text),
  public.admin_correct_recipient(text, uuid, uuid, text, text, text, text)
  from public, anon;
grant execute on function
  public.get_booking_qris(uuid), public.get_damages_qris(uuid),
  public.move_booking_qris(uuid, text), public.move_damages_qris(uuid, text),
  public.move_qris_bulk(uuid, text), public.cancel_bookings_by_qris(uuid, text),
  public.admin_correct_recipient(text, uuid, uuid, text, text, text, text)
  to authenticated;
