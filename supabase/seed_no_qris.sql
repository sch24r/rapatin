-- =====================================================================
-- DIBANGKITKAN oleh `flutter test tool/gen_seed.dart`. Jangan diedit manual.
-- Jalankan SETELAH seed.sql untuk mendemokan skenario "QRIS belum tersedia".
-- =====================================================================
update public.payment_settings set qris_emv = null, merchant_name = null, nmid = null, qris_version_id = null where id;
