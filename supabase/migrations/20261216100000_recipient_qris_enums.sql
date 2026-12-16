-- Nilai enum baru dipisah dari migrasi yang memakainya (tak boleh dipakai dalam
-- transaksi yang sama dengan ALTER TYPE ... ADD VALUE).
alter type public.notification_type add value if not exists 'recipient_corrected';
alter type public.notification_type add value if not exists 'qris_changed';
