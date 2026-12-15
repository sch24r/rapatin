-- Nilai enum baru dipisah dari migrasi yang memakainya: nilai baru tak boleh
-- dipakai dalam transaksi yang sama dengan ALTER TYPE ... ADD VALUE.
alter type public.booking_status add value if not exists 'partially_paid' after 'awaiting_verification';

alter type public.notification_type add value if not exists 'payment_partial';
alter type public.notification_type add value if not exists 'topup_issued';
alter type public.notification_type add value if not exists 'dispute_responded';
alter type public.notification_type add value if not exists 'dispute_overdue';
alter type public.notification_type add value if not exists 'renter_warning';
alter type public.notification_type add value if not exists 'damage_claim';
alter type public.notification_type add value if not exists 'refund_account_needed';

alter type public.dispute_outcome add value if not exists 'damages';
