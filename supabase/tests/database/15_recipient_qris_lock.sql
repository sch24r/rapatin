-- Rekening dan QRIS dikunci per transaksi; koreksi rekening hanya lewat admin + bukti Bantuan.
-- Modul: migrasi 20261216100100 (qris_versions, snapshot rekening, admin_correct_recipient).
select * from no_plan();
create temp table ctx (k text primary key, v text);
create function pg_temp.b(k text) returns uuid language sql as $$ select v::uuid from ctx where ctx.k = $1 $$;
-- Ganti QRIS dengan EMV valid lain (nama merchant sama panjang, CRC dihitung ulang).
create function pg_temp.emv(p_from text, p_to text) returns text language sql as $$
  select replace(left(v, length(v) - 4), p_from, p_to) || public.qris_crc16(replace(left(v, length(v) - 4), p_from, p_to))
  from (select qris_emv as v from public.payment_settings) s
$$;

-- ===== QRIS: versi dikunci saat booking dibuat =====
insert into ctx select 'q1', qris_version_id::text from public.payment_settings;
select isnt((select v from ctx where k = 'q1'), null, 'seed: QRIS aktif punya versi');
insert into ctx select 'emv1', qris_emv from public.payment_settings;
insert into ctx select 'a', tests.new_booking(1, 70, 10)::text;
select is((select qris_version_id::text from public.bookings where id = pg_temp.b('a')), (select v from ctx where k = 'q1'), 'booking mengunci versi QRIS aktif');

insert into ctx select 'emv2', pg_temp.emv('RAPATIN', 'RAPATAN');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.admin(), (select v from ctx where k = 'emv2')), 'admin memasang QRIS baru');
insert into ctx select 'q2', qris_version_id::text from public.payment_settings;
select isnt((select v from ctx where k = 'q2'), (select v from ctx where k = 'q1'), 'QRIS baru = versi baru');
select is((select qris_version_id::text from public.bookings where id = pg_temp.b('a')), (select v from ctx where k = 'q1'), 'booking berjalan tetap memakai QRIS lama');
select is(tests.as_user(tests.renter(1), format('select qris_emv from public.get_booking_qris(%L)', pg_temp.b('a'))), (select v from ctx where k = 'emv1'), 'penyewa membaca QRIS lama untuk bookingnya');
insert into ctx select 'b', tests.new_booking(2, 71, 10)::text;
select is((select qris_version_id::text from public.bookings where id = pg_temp.b('b')), (select v from ctx where k = 'q2'), 'booking baru memakai QRIS baru');
select throws_ok(format($q$select tests.call(%L, $x$select * from public.get_booking_qris(%L)$x$)$q$, tests.renter(2), pg_temp.b('a')), 'forbidden', 'penyewa lain tidak bisa membaca QRIS booking orang');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.admin(), (select v from ctx where k = 'emv2')), 'pasang QRIS yang sama');
select is((select count(*)::int from public.qris_versions), 2, 'QRIS yang sama tidak menambah versi');

-- bukti bayar tercatat untuk QRIS transaksinya
select tests.accept(pg_temp.b('a'));
insert into ctx select 'pay_a', tests.pay(pg_temp.b('a'), 'qlock-a')::text;
select is((select qris_version_id::text from public.payments where id = pg_temp.b('pay_a')), (select v from ctx where k = 'q1'), 'bukti bayar mencatat versi QRIS booking');

-- ===== Pindahkan satu transaksi =====
select throws_ok(format($q$select tests.call(%L, $x$select public.move_booking_qris(%L, 'merchant tutup')$x$)$q$, tests.admin(), pg_temp.b('a')), 'invalid_status', 'bukti sedang diperiksa: tidak bisa dipindah');
select tests.verify(pg_temp.b('pay_a'), false);
select throws_ok(format($q$select tests.call(%L, $x$select public.move_booking_qris(%L, 'merchant tutup')$x$)$q$, tests.renter(1), pg_temp.b('a')), 'forbidden', 'penyewa tidak bisa memindahkan QRIS');
select throws_ok(format($q$select tests.call(%L, $x$select public.move_booking_qris(%L, '')$x$)$q$, tests.admin(), pg_temp.b('a')), 'reason_required', 'alasan wajib');
select lives_ok(format($q$select tests.call(%L, $x$select public.move_booking_qris(%L, 'merchant lama tutup')$x$)$q$, tests.admin(), pg_temp.b('a')), 'admin memindahkan booking ke QRIS aktif');
select is((select qris_version_id::text from public.bookings where id = pg_temp.b('a')), (select v from ctx where k = 'q2'), 'booking pindah ke versi aktif');
select is((select count(*)::int from public.notifications where type = 'qris_changed' and booking_id = pg_temp.b('a')), 1, 'penyewa diberi tahu QRIS berubah');
select throws_ok(format($q$select tests.call(%L, $x$select public.move_booking_qris(%L, 'lagi')$x$)$q$, tests.admin(), pg_temp.b('a')), 'already_processed', 'sudah memakai QRIS aktif');

-- ===== Pindah massal =====
insert into ctx select 'c', tests.new_booking(3, 72, 10)::text;
insert into ctx select 'd', tests.new_booking(4, 73, 10)::text;
insert into ctx select 'emv3', pg_temp.emv('RAPATAN', 'RAPATUN');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.admin(), (select v from ctx where k = 'emv3')), 'admin memasang QRIS ketiga');
insert into ctx select 'q3', qris_version_id::text from public.payment_settings;
select throws_ok(format($q$select tests.call(%L, $x$select public.move_qris_bulk(%L, 'x')$x$)$q$, tests.renter(1), (select v from ctx where k = 'q2')), 'forbidden', 'massal: hanya admin');
select throws_ok(format($q$select tests.call(%L, $x$select public.move_qris_bulk(%L, 'x')$x$)$q$, tests.admin(), (select v from ctx where k = 'q3')), 'already_processed', 'massal: versi aktif tidak dipindah');
select is(tests.as_user(tests.admin(), format($q$select public.move_qris_bulk(%L, 'merchant lama tutup')$q$, (select v from ctx where k = 'q2')))::int, 4, 'pindah massal: 4 booking di versi lama');
select is((select count(*)::int from public.bookings where id in (pg_temp.b('a'), pg_temp.b('b'), pg_temp.b('c'), pg_temp.b('d')) and qris_version_id::text = (select v from ctx where k = 'q3')), 4, 'semua booking uji kini di QRIS aktif');

-- ===== Batalkan massal =====
insert into ctx select 'e', tests.new_booking(1, 74, 10)::text;
insert into ctx select 'f', tests.new_booking(2, 75, 10)::text;
select tests.accept(pg_temp.b('f'));
select tests.pay(pg_temp.b('f'), 'qlock-f', 2);
insert into ctx select 'emv4', pg_temp.emv('RAPATUN', 'RAPATEN');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.admin(), (select v from ctx where k = 'emv4')), 'admin memasang QRIS keempat');
select throws_ok(format($q$select tests.call(%L, $x$select public.cancel_bookings_by_qris(%L, '')$x$)$q$, tests.admin(), (select v from ctx where k = 'q3')), 'reason_required', 'batal massal: alasan wajib');
select is(tests.as_user(tests.admin(), format($q$select public.cancel_bookings_by_qris(%L, 'merchant lama tutup')$q$, (select v from ctx where k = 'q3')))::jsonb, '{"cancelled": 5, "skipped": 1}'::jsonb, 'batal massal: 5 dibatalkan, 1 dengan bukti dilewati');
select is((select status::text from public.bookings where id = pg_temp.b('e')), 'cancelled', 'booking di QRIS lama dibatalkan');
select is((select status::text from public.bookings where id = pg_temp.b('f')), 'awaiting_verification', 'booking dengan bukti tidak dibatalkan massal');

-- hapus QRIS: booking berjalan tetap bisa dibaca QRIS-nya, booking baru diblokir
select lives_ok(format($q$select tests.call(%L, $x$select public.clear_qris()$x$)$q$, tests.admin()), 'admin menghapus QRIS');
select is(tests.as_user(tests.renter(2), format('select qris_emv from public.get_booking_qris(%L)', pg_temp.b('f'))), (select v from ctx where k = 'emv3'), 'booking berjalan tetap punya QRIS-nya sesudah QRIS dihapus');
select throws_ok($q$select tests.new_booking(1, 76, 10)$q$, 'qris_unavailable', 'booking baru diblokir tanpa QRIS');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.admin(), (select v from ctx where k = 'emv4')), 'QRIS dipasang lagi');
select is((select count(*)::int from public.qris_versions where qris_emv = (select v from ctx where k = 'emv4')), 1, 'QRIS yang sama dipasang ulang: versi dipakai ulang');

-- ===== Rekening pencairan terkunci per payout =====
insert into ctx select 'p1', tests.paid_booking(80, 10, 'lock-p1')::text;
insert into ctx select 'old_acc', recipient_account_number from public.payouts where booking_id = pg_temp.b('p1');
select is((select recipient_account_number::text from public.payouts where booking_id = pg_temp.b('p1')), (select bank_account_number::text from public.profiles where id = tests.partner(1)), 'payout mengunci rekening mitra saat lunas');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_payout_account('BRI', '9998887776', 'Mitra Baru')$x$)$q$, tests.partner(1)), 'mitra ganti rekening');
select is((select recipient_account_number::text from public.payouts where booking_id = pg_temp.b('p1')), (select v from ctx where k = 'old_acc'), 'payout lama tidak ikut berubah');
select is((select count(*)::int from public.notifications where type = 'recipient_corrected' and recipient_id = tests.partner(1)), 1, 'mitra diberi tahu rekening diganti');
insert into ctx select 'p2', tests.paid_booking(81, 10, 'lock-p2')::text;
select is((select recipient_account_number::text from public.payouts where booking_id = pg_temp.b('p2')), '9998887776', 'booking berikutnya memakai rekening baru');

-- mitra tanpa rekening: booking baru ditolak; payout tak bisa lahir kosong
insert into ctx select 'z', tests.new_booking(2, 86, 10)::text;
select tests.accept(pg_temp.b('z'));
insert into ctx select 'pay_z', tests.pay(pg_temp.b('z'), 'lock-z', 2)::text;
select set_config('app.payout_account', 'on', true);
update public.profiles set bank_name = null, bank_account_number = null, bank_account_name = null where id = tests.partner(1);
select set_config('app.payout_account', 'off', true);
select throws_ok($q$select tests.new_booking(1, 82, 10)$q$, 'partner_no_account', 'booking ditolak: mitra belum punya rekening');
select throws_ok(format($q$select tests.verify(%L)$q$, pg_temp.b('pay_z')), 'partner_no_account', 'payout tidak bisa lahir tanpa rekening');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_payout_account('BRI', '9998887776', 'Mitra Baru')$x$)$q$, tests.partner(1)), 'mitra mengisi rekening lagi');

-- ===== Refund: sekali isi =====
insert into ctx select 'r1', tests.paid_booking(83, 10, 'lock-r1')::text;
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, null, 'BCA', '1234567890', 'Penyewa Satu', false)$x$)$q$, tests.renter(1), pg_temp.b('r1')), 'penyewa batal dengan rekening refund');
select throws_ok(format($q$select tests.call(%L, $x$select public.submit_refund_account(%L, 'BNI', '5551112223', 'Penyewa Satu')$x$)$q$, tests.renter(1), pg_temp.b('r1')), 'refund_account_locked', 'rekening refund yang sudah diisi tidak bisa diganti');

insert into ctx select 'h', tests.paid_booking(84, 10, 'lock-h')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('h');
insert into ctx select 'dh', tests.as_user(tests.renter(1), format($q$select (public.open_dispute(%L, 'Proyektor mati total sejak awal', array['dispute-evidence/z.jpg'])).id$q$, pg_temp.b('h')));
update public.disputes set respond_by = now() - interval '1 minute' where id = pg_temp.b('dh');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'full_refund')$x$)$q$, tests.admin(), pg_temp.b('dh')), 'admin putuskan refund penuh');
select lives_ok(format($q$select tests.call(%L, $x$select public.submit_refund_account(%L, 'BCA', '1234567890', 'Penyewa Satu')$x$)$q$, tests.renter(1), pg_temp.b('h')), 'penyewa mengisi rekening refund (sekali)');
select throws_ok(format($q$select tests.call(%L, $x$select public.submit_refund_account(%L, 'BNI', '5551112223', 'Penyewa Satu')$x$)$q$, tests.renter(1), pg_temp.b('h')), 'refund_account_locked', 'pengisian kedua ditolak');

-- ===== Ganti rugi: rekening mitra dan QRIS dikunci saat keputusan =====
insert into ctx select 'g', tests.paid_booking(85, 10, 'lock-g')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('g');
insert into ctx select 'dg', tests.as_user(tests.partner(1), format($q$select (public.open_dispute(%L, 'Meja patah', array['dispute-evidence/m.jpg'], 100000)).id$q$, pg_temp.b('g')));
update public.disputes set respond_by = now() - interval '1 minute' where id = pg_temp.b('dg');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'damages', null, 'Ya', 100000)$x$)$q$, tests.admin(), pg_temp.b('dg')), 'admin putuskan ganti rugi');
select is((select damages_recipient_account_number::text from public.disputes where id = pg_temp.b('dg')), '9998887776', 'ganti rugi mengunci rekening mitra saat keputusan');
select is((select damages_qris_version_id::text from public.disputes where id = pg_temp.b('dg')), (select qris_version_id::text from public.payment_settings), 'ganti rugi mengunci versi QRIS aktif');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_payout_account('BCA', '5554443332', 'Mitra Tiga')$x$)$q$, tests.partner(1)), 'mitra ganti rekening lagi');
select is((select damages_recipient_account_number::text from public.disputes where id = pg_temp.b('dg')), '9998887776', 'rekening ganti rugi tidak ikut berubah');
select is(tests.as_user(tests.renter(1), format('select qris_emv from public.get_damages_qris(%L)', pg_temp.b('dg'))), (select v from ctx where k = 'emv4'), 'penyewa membaca QRIS ganti rugi');
select throws_ok(format($q$select tests.call(%L, $x$select * from public.get_damages_qris(%L)$x$)$q$, tests.renter(2), pg_temp.b('dg')), 'forbidden', 'penyewa lain tidak bisa membaca QRIS ganti rugi');

-- ===== Koreksi rekening oleh admin =====
-- Item dibuat "1 jam lalu" supaya pesan di transaksi ini dianggap sesudahnya.
update public.bookings set paid_at = now() - interval '1 hour' where id = pg_temp.b('p1');
update public.cancellations set requested_at = now() - interval '1 hour' where booking_id = pg_temp.b('h');
update public.disputes set resolved_at = now() - interval '1 hour' where id = pg_temp.b('dg');
insert into ctx select 'pid', id::text from public.payouts where booking_id = pg_temp.b('p1');
insert into ctx select 'cid', id::text from public.cancellations where booking_id = pg_temp.b('h');
insert into ctx select 'th_m', tests.as_user(tests.partner(1), $q$select public.send_support_message(null, 'Nomor rekening saya salah ketik', 'Rekening')$q$);
insert into ctx select 'th_r', tests.as_user(tests.renter(1), $q$select public.send_support_message(null, 'Rekening refund saya salah', 'Rekening')$q$);
update public.support_messages set created_at = now() - interval '2 hours' where thread_id = pg_temp.b('th_m');

select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '1112223334', 'Mitra Benar', 'salah ketik')$x$)$q$, tests.partner(1), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'forbidden', 'koreksi: hanya admin');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, null, 'BCA', '1112223334', 'Mitra Benar', 'salah ketik')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid')), 'correction_evidence_required', 'koreksi: tanpa thread ditolak');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '1112223334', 'Mitra Benar', 'salah ketik')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_r')), 'correction_evidence_required', 'koreksi: thread orang lain ditolak');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '1112223334', 'Mitra Benar', 'salah ketik')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'correction_evidence_required', 'koreksi: pesan pemilik lebih tua dari item ditolak');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '123', 'Mitra Benar', 'salah ketik')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'recipient_account_invalid', 'koreksi: rekening tidak valid');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '1112223334', 'Mitra Benar', '')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'reason_required', 'koreksi: alasan wajib');

-- mitra menulis lagi (pesan baru, sesudah item dibuat) → koreksi sah
select tests.as_user(tests.partner(1), format($q$select public.send_support_message(%L, 'Mohon dikoreksi ke 1112223334 a.n. Mitra Benar', null)$q$, pg_temp.b('th_m')));
select lives_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '1112223334', 'Mitra Benar', 'salah ketik nomor')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'koreksi payout dengan bukti thread');
select is((select recipient_account_number::text from public.payouts where id = pg_temp.b('pid')), '1112223334', 'rekening payout berubah');
select is((select old_account_number from public.recipient_corrections where item_id = pg_temp.b('pid')), (select v from ctx where k = 'old_acc'), 'riwayat menyimpan rekening lama');
select is((select count(*)::int from public.notifications where type = 'recipient_corrected' and recipient_id = tests.partner(1) and title like '%dikoreksi admin'), 1, 'pemilik diberi tahu koreksi');
select is((select count(*)::int from public.admin_logs where action = 'correct_recipient'), 1, 'koreksi tercatat di log admin');
select lives_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BNI', '2223334445', 'Mitra Benar', 'koreksi lagi')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'koreksi kedua diperbolehkan (tanpa batas)');
select is((select count(*)::int from public.recipient_corrections where item_id = pg_temp.b('pid')), 2, 'dua koreksi tercatat');

-- refund: pemilik = penyewa
select tests.as_user(tests.renter(1), format($q$select public.send_support_message(%L, 'Rekening refund salah, yang benar 7778889990', null)$q$, pg_temp.b('th_r')));
select lives_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('refund', %L, %L, 'BCA', '7778889990', 'Penyewa Satu', 'salah ketik')$x$)$q$, tests.admin(), (select v from ctx where k = 'cid'), pg_temp.b('th_r')), 'koreksi refund dengan thread penyewa');
select is((select refund_account_number::text from public.cancellations where id = pg_temp.b('cid')), '7778889990', 'rekening refund berubah');

-- ganti rugi: pemilik = mitra
select tests.as_user(tests.partner(1), format($q$select public.send_support_message(%L, 'Rekening ganti rugi tolong diganti', null)$q$, pg_temp.b('th_m')));
select lives_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('damages', %L, %L, 'BCA', '4445556667', 'Mitra Benar', 'rekening salah')$x$)$q$, tests.admin(), pg_temp.b('dg'), pg_temp.b('th_m')), 'koreksi ganti rugi dengan thread mitra');
select is((select damages_recipient_account_number::text from public.disputes where id = pg_temp.b('dg')), '4445556667', 'rekening ganti rugi berubah');

-- item final tidak bisa dikoreksi
update public.payouts set status = 'paid' where id = pg_temp.b('pid');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('payout', %L, %L, 'BCA', '1112223334', 'Mitra Benar', 'terlambat')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'invalid_status', 'payout yang sudah dibayar tidak bisa dikoreksi');
select throws_ok(format($q$select tests.call(%L, $x$select public.admin_correct_recipient('lainnya', %L, %L, 'BCA', '1112223334', 'Mitra Benar', 'x')$x$)$q$, tests.admin(), (select v from ctx where k = 'pid'), pg_temp.b('th_m')), 'invalid_kind', 'jenis tidak dikenal ditolak');

-- ===== verify_venue: mitra tanpa rekening tidak bisa disetujui =====
update public.venues set verification = 'pending' where id = tests.id(3,5);
update public.profiles set bank_name = null where id = tests.partner(5);
select throws_ok(format($q$select tests.call(%L, $x$select public.verify_venue(%L, true)$x$)$q$, tests.admin(), tests.id(3,5)), 'partner_no_account', 'verify_venue menolak mitra tanpa rekening');
update public.profiles set bank_name = 'BCA' where id = tests.partner(5);
select lives_ok(format($q$select tests.call(%L, $x$select public.verify_venue(%L, true)$x$)$q$, tests.admin(), tests.id(3,5)), 'verify_venue setuju bila rekening ada');

select * from finish();
rollback;
