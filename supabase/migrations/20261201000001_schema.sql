-- =====================================================================
-- Rapatin — skema dasar (0001). Semua nama dalam bahasa Inggris.
-- Sumber aturan: docs/booking-rules.md. Padanan Dart: lib/domain/.
-- RLS diaktifkan di 0003 bersama kebijakannya (jangan dijalankan terpisah).
-- =====================================================================

create extension if not exists btree_gist;

-- ---------------------------------------------------------------------
-- Enum
-- ---------------------------------------------------------------------
create type public.user_role as enum ('renter', 'partner', 'admin');
create type public.booking_status as enum (
  'pending_confirmation', 'awaiting_payment', 'awaiting_verification',
  'paid', 'completed', 'rejected', 'expired', 'cancelled', 'no_show'
);
create type public.payment_status as enum ('pending', 'valid', 'rejected');
create type public.refund_status as enum ('processing', 'done');
create type public.cancelled_by as enum ('renter', 'partner', 'admin');
create type public.payout_status as enum ('held', 'ready', 'paid', 'cancelled');
create type public.reject_reason as enum ('full', 'closed', 'event');
create type public.verification_status as enum ('pending', 'verified', 'rejected');
create type public.reschedule_status as enum ('pending', 'approved', 'rejected', 'lapsed');
create type public.dispute_status as enum ('open', 'resolved');
create type public.dispute_outcome as enum (
  'release', 'full_refund', 'partial_refund', 'noted', 'warning'
);
create type public.penalty_reason as enum ('partner_cancel', 'dispute_upheld');
create type public.facility as enum (
  'private_room', 'projector', 'power_outlet', 'wifi', 'whiteboard', 'air_conditioner'
);
create type public.notification_type as enum (
  'booking_requested', 'response_reminder', 'booking_accepted', 'booking_rejected',
  'booking_expired_no_response', 'payment_reminder', 'payment_expired',
  'proof_received', 'proof_rejected', 'booking_paid',
  'reschedule_requested', 'reschedule_approved', 'reschedule_rejected', 'reschedule_lapsed',
  'booking_cancelled_by_renter', 'booking_cancelled_by_partner',
  'booking_cancelled_force_majeure', 'refund_processing', 'refund_done',
  'event_reminder_renter', 'event_reminder_partner', 'event_started', 'no_show',
  'dispute_opened', 'dispute_resolved', 'payout_ready', 'payout_paid',
  'venue_approved', 'venue_rejected', 'partner_penalty', 'rating_request', 'review_replied'
);

-- ---------------------------------------------------------------------
-- Pengaturan platform (1 baris). Angka sama dengan lib/core/policy/booking_policy.dart
-- ---------------------------------------------------------------------
create table public.platform_settings (
  id boolean primary key default true check (id),
  service_fee integer not null default 3000,
  partner_fee integer not null default 20000,
  cleaning_buffer_minutes integer not null default 30,
  min_lead_minutes integer not null default 180,
  partner_response_business_minutes integer not null default 60,
  partner_response_reminder_minutes integer not null default 50,
  payment_window_minutes integer not null default 120,
  payment_window_same_day_minutes integer not null default 30,
  payment_reminder_before_minutes integer not null default 15,
  reupload_window_minutes integer not null default 30,
  max_reuploads integer not null default 2,
  admin_open_minute integer not null default 480,
  admin_close_minute integer not null default 1200,
  cancel_deadline_hours integer not null default 24,
  check_in_opens_before_minutes integer not null default 30,
  no_show_tolerance_minutes integer not null default 30,
  renter_reminder_hours integer not null default 24,
  partner_reminder_hours integer not null default 2,
  dispute_window_after_end_hours integer not null default 24,
  payout_ready_after_end_hours integer not null default 24,
  max_reschedules integer not null default 1
);
insert into public.platform_settings default values;

-- Pengaturan pembayaran (1 baris): QRIS statis (teks EMV) + rekening transfer keluar.
create table public.payment_settings (
  id boolean primary key default true check (id),
  qris_emv text,
  merchant_name text,
  nmid text,
  disbursement_bank text,
  disbursement_account_number text,
  disbursement_account_name text,
  updated_by uuid,
  updated_at timestamptz
);
insert into public.payment_settings default values;

-- ---------------------------------------------------------------------
-- Akun
-- ---------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.user_role not null,
  name varchar(150) not null,
  email varchar(255) not null unique,
  phone varchar(20),
  campus varchar(150),
  partner_position varchar(30),
  avatar_path text,
  bank_name varchar(100),
  bank_account_number varchar(50),
  bank_account_name varchar(150),
  created_at timestamptz not null default now()
);

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  name varchar(150) not null,
  type varchar(60) not null default 'Organisasi',
  position varchar(60) not null default 'Ketua',
  campus varchar(150),
  group_size integer,
  budget_per_person integer,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Tempat
-- ---------------------------------------------------------------------
create table public.venues (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null unique references public.profiles (id),
  name varchar(150) not null,
  area varchar(100) not null default '',
  address text not null,
  description text,
  open_minute integer not null check (open_minute between 0 and 1439),
  close_minute integer not null check (close_minute between 1 and 1440),
  closed_weekdays integer[] not null default '{}',
  photos text[] not null default '{}',
  facilities public.facility[] not null default '{}',
  house_rules text,
  price_includes_tax boolean not null default false,
  verification public.verification_status not null default 'pending',
  verification_note text,
  verified_by uuid references public.profiles (id),
  verified_at timestamptz,
  rating numeric(2, 1) not null default 0,
  rating_count integer not null default 0,
  created_at timestamptz not null default now(),
  check (close_minute > open_minute)
);

-- Kontak kafe: dibaca penyewa hanya setelah booking lunas (lihat RLS).
create table public.venue_contacts (
  venue_id uuid primary key references public.venues (id) on delete cascade,
  phone varchar(30) not null,
  whatsapp varchar(30)
);

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  venue_id uuid not null references public.venues (id) on delete cascade,
  name varchar(100) not null,
  capacity_min integer not null check (capacity_min > 0),
  capacity_max integer not null,
  hourly_rate integer not null default 0 check (hourly_rate >= 0),
  min_order_per_person integer not null default 0 check (min_order_per_person >= 0),
  max_duration_hours integer not null default 3 check (max_duration_hours >= 1),
  facilities public.facility[] not null default '{}',
  photo text,
  is_active boolean not null default true,
  check (capacity_max >= capacity_min)
);

create table public.menu_items (
  id uuid primary key default gen_random_uuid(),
  venue_id uuid not null references public.venues (id) on delete cascade,
  name varchar(150) not null,
  description text,
  price integer not null check (price >= 0),
  photo text
);

create table public.promos (
  id uuid primary key default gen_random_uuid(),
  venue_id uuid not null references public.venues (id) on delete cascade,
  name varchar(150) not null,
  start_minute integer not null,
  end_minute integer not null,
  weekdays integer[] not null,
  percent integer not null check (percent between 1 and 100),
  min_guests integer,
  is_active boolean not null default true
);

create table public.promo_rooms (
  promo_id uuid references public.promos (id) on delete cascade,
  room_id uuid references public.rooms (id) on delete cascade,
  primary key (promo_id, room_id)
);

create table public.slot_blocks (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  reason varchar(100),
  weekly_repeat boolean not null default false
);

-- ---------------------------------------------------------------------
-- Booking
-- ---------------------------------------------------------------------
-- Rentang terkunci = [mulai, selesai + jeda bersih-bersih 30 menit).
-- Dideklarasikan immutable karena hanya aritmatika menit.
create function public.booking_range(s timestamptz, e timestamptz)
returns tstzrange
language sql
immutable
set search_path = ''
as $$ select tstzrange(s, e + interval '30 minutes', '[)') $$;

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  code varchar(12) not null unique,
  renter_id uuid not null references public.profiles (id),
  organization_id uuid not null references public.organizations (id),
  room_id uuid not null references public.rooms (id),
  venue_id uuid not null references public.venues (id),
  promo_id uuid references public.promos (id),
  event_name varchar(150) not null,
  notes text,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  guest_count integer not null check (guest_count > 0),
  room_fee integer not null,
  min_order_total integer not null,
  discount integer not null default 0,
  service_fee integer not null default 3000,
  unique_code integer not null default 0 check (unique_code between 0 and 999),
  total_amount integer not null,
  status public.booking_status not null default 'pending_confirmation',
  reject_reason public.reject_reason,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  response_deadline timestamptz not null,
  payment_deadline timestamptz,
  payment_paused_remaining_seconds integer,
  reupload_deadline timestamptz,
  reupload_count integer not null default 0,
  paid_at timestamptz,
  cancel_deadline timestamptz,
  checked_in_at timestamptz,
  completed_at timestamptz,
  reschedule_count integer not null default 0,
  cancelled_by public.cancelled_by,
  cancel_reason text,
  cancelled_at timestamptz,
  check (ends_at > starts_at),
  -- Tidak boleh dua booking menahan ruang yang sama pada rentang (termasuk jeda).
  constraint bookings_no_overlap exclude using gist (
    room_id with =,
    public.booking_range(starts_at, ends_at) with &&
  ) where (status in ('awaiting_payment', 'awaiting_verification', 'paid'))
);

create index bookings_renter_idx on public.bookings (renter_id, created_at desc);
create index bookings_venue_idx on public.bookings (venue_id, starts_at);
create index bookings_status_idx on public.bookings (status);

-- Kode unik tidak boleh bentrok di antara booking belum lunas dengan nominal dasar sama.
create unique index bookings_unique_code_idx on public.bookings (
  (room_fee + min_order_total - discount + service_fee), unique_code
) where unique_code > 0 and status in ('awaiting_payment', 'awaiting_verification');

-- ---------------------------------------------------------------------
-- Uang
-- ---------------------------------------------------------------------
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id) on delete cascade,
  proof_path text not null,
  proof_hash text not null,
  transferred_amount integer not null,
  sender_bank varchar(50) not null,
  sender_account_name varchar(150) not null check (length(btrim(sender_account_name)) >= 3),
  status public.payment_status not null default 'pending',
  reject_reason text,
  admin_id uuid references public.profiles (id),
  uploaded_at timestamptz not null default now(),
  verified_at timestamptz
);
-- 1 struk tidak boleh dipakai dua pembayaran (kecuali yang sudah ditolak).
create unique index payments_proof_hash_idx on public.payments (proof_hash)
  where status <> 'rejected';
create index payments_booking_idx on public.payments (booking_id);

create table public.cancellations (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings (id) on delete cascade,
  cancelled_by public.cancelled_by not null,
  reason text,
  refund_amount integer not null default 0,
  status public.refund_status not null default 'processing',
  force_majeure boolean not null default false,
  refund_bank varchar(50),
  refund_account_number varchar(50),
  refund_account_name varchar(150),
  sent_from_bank varchar(50),
  sent_from_account_name varchar(150),
  transfer_reference varchar(100),
  proof_path text,
  admin_id uuid references public.profiles (id),
  requested_at timestamptz not null default now(),
  completed_at timestamptz
);

create table public.payouts (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings (id) on delete cascade,
  partner_id uuid not null references public.profiles (id),
  gross integer not null,
  partner_fee integer not null,
  net integer not null check (net >= 0),
  status public.payout_status not null default 'held',
  held_by_dispute boolean not null default false,
  ready_at timestamptz not null,
  -- Snapshot rekening mitra saat payout dibuat.
  recipient_bank varchar(100) not null default '',
  recipient_account_number varchar(50) not null default '',
  recipient_account_name varchar(150) not null default '',
  -- Rekening Rapatin yang dipakai mengirim.
  sent_from_bank varchar(50),
  sent_from_account_name varchar(150),
  transfer_reference varchar(100),
  proof_path text,
  admin_id uuid references public.profiles (id),
  paid_at timestamptz
);
create index payouts_partner_idx on public.payouts (partner_id, status);

create table public.reschedule_requests (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id) on delete cascade,
  old_starts_at timestamptz not null,
  old_ends_at timestamptz not null,
  new_starts_at timestamptz not null,
  new_ends_at timestamptz not null,
  status public.reschedule_status not null default 'pending',
  requested_at timestamptz not null default now(),
  response_deadline timestamptz not null,
  responded_at timestamptz
);

create table public.disputes (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id) on delete cascade,
  reporter_id uuid not null references public.profiles (id),
  reporter_role public.user_role not null,
  description text not null,
  evidence_paths text[] not null default '{}',
  status public.dispute_status not null default 'open',
  partner_response text,
  partner_evidence_paths text[] not null default '{}',
  partner_responded_at timestamptz,
  outcome public.dispute_outcome,
  partial_refund_amount integer,
  admin_note text,
  admin_id uuid references public.profiles (id),
  opened_at timestamptz not null default now(),
  resolved_at timestamptz,
  unique (booking_id, reporter_id)
);

create table public.partner_penalties (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.profiles (id),
  booking_id uuid not null references public.bookings (id) on delete cascade,
  reason public.penalty_reason not null,
  created_at timestamptz not null default now()
);

create table public.ratings (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings (id) on delete cascade,
  value integer not null check (value between 1 and 5),
  labels text[] not null default '{}',
  comment text,
  -- Ulasan tampil publik; penyewa memilih menampilkan atau menyamarkan namanya.
  anonymous boolean not null default false,
  reply text check (reply is null or char_length(reply) <= 500),
  replied_at timestamptz,
  -- Moderasi admin: ulasan disembunyikan dari daftar publik (data tetap tersimpan).
  hidden_at timestamptz,
  hidden_reason text,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Notifikasi, bantuan, log
-- ---------------------------------------------------------------------
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  type public.notification_type not null,
  booking_id uuid references public.bookings (id) on delete cascade,
  title varchar(150) not null,
  body text not null default '',
  data jsonb not null default '{}',
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index notifications_recipient_idx on public.notifications (recipient_id, created_at desc);
-- Pengingat terjadwal tidak boleh terkirim dua kali.
create unique index notifications_once_idx on public.notifications (recipient_id, booking_id, type)
  where type in (
    'response_reminder', 'event_reminder_renter', 'event_reminder_partner', 'event_started'
  );

create table public.support_threads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  subject varchar(200) not null,
  needs_reply boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.support_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.support_threads (id) on delete cascade,
  sender_id uuid not null references public.profiles (id),
  body text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create table public.admin_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.profiles (id),
  action varchar(50) not null,
  table_name varchar(50) not null,
  row_id text not null,
  note text,
  created_at timestamptz not null default now()
);
create index admin_logs_created_idx on public.admin_logs (created_at desc);

-- Peran akun tidak boleh diubah setelah dibuat.
create function public.forbid_role_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.role is distinct from old.role then
    raise exception 'role_immutable';
  end if;
  return new;
end $$;

create trigger profiles_role_immutable
  before update on public.profiles
  for each row execute function public.forbid_role_change();
