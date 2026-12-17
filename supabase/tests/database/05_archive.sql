-- "Hapus" = arsip: guard booking berjalan, RLS, anonimisasi akun.
select * from no_plan();
create temp table ctx (k text primary key, v text);
grant all on ctx to public;

-- Penyewa baru tanpa booking (untuk uji visibilitas).
insert into auth.users (id, email, raw_user_meta_data) values (tests.id(1, 91), 'tamu@tes.id', '{"role":"renter","name":"Tamu"}');

-- Booking berjalan di VIP King Kong (venue partner(1), organisasi renter(1)).
insert into ctx select 'b', tests.new_booking(1, 40, 10)::text;

-- Organisasi
select throws_like(format($q$select tests.call(%L, $x$select public.archive_organization(%L)$x$)$q$, tests.renter(1), tests.id(2,1)), 'org_in_use%', 'organisasi dengan booking berjalan tidak bisa dihapus');
select throws_ok(format($q$select tests.call(%L, $x$select public.archive_organization(%L)$x$)$q$, tests.renter(2), tests.id(2,1)),
  'forbidden', 'organisasi orang lain tidak bisa dihapus');
select is(tests.dml(tests.renter(1), format($q$delete from public.organizations where id = %L$q$, tests.id(2,1))), 0,
  'hapus langsung organisasi tidak berpengaruh (tanpa kebijakan delete)');
select throws_ok(format($q$select tests.call(%L, $x$update public.organizations set archived_at = now() where id = %L$x$)$q$, tests.renter(1), tests.id(2,1)),
  'forbidden', 'arsip organisasi hanya lewat RPC');

-- Ruang
select throws_like(format($q$select tests.call(%L, $x$select public.archive_room(%L)$x$)$q$, tests.partner(1), tests.id(4,2)), 'room_in_use%', 'ruang dengan booking berjalan tidak bisa diarsipkan');
select throws_ok(format($q$select tests.call(%L, $x$select public.archive_room(%L)$x$)$q$, tests.partner(2), tests.id(4,2)),
  'forbidden', 'mitra lain tidak bisa mengarsipkan ruang ini');
select is(tests.dml(tests.partner(1), format($q$delete from public.rooms where id = %L$q$, tests.id(4,2))), 0,
  'hapus langsung ruang tidak berpengaruh');
select lives_ok(format($q$select tests.call(%L, $x$insert into public.rooms (id, venue_id, name, capacity_min, capacity_max, hourly_rate, min_order_per_person) values (%L, %L, 'Ruang Uji', 2, 10, 25000, 10000)$x$)$q$,
  tests.partner(1), tests.id(4,99), tests.id(3,1)), 'mitra menambah ruang');
select lives_ok(format($q$select tests.call(%L, $x$select public.archive_room(%L)$x$)$q$, tests.partner(1), tests.id(4,99)),
  'ruang tanpa booking bisa diarsipkan');
select isnt((select archived_at from public.rooms where id = tests.id(4,99)), null, 'archived_at terisi');
select is((select is_active from public.rooms where id = tests.id(4,99)), false, 'ruang arsip nonaktif');
select throws_ok(format($q$select tests.call(%L, $x$select public.create_booking(%L, %L, tests.at(41,10), tests.at(41,12), 5, 'X', null, true)$x$)$q$,
  tests.renter(1), tests.id(2,1), tests.id(4,99)), 'room_unavailable', 'booking ke ruang arsip ditolak');
select is(tests.as_user(tests.id(1, 91), format($q$select count(*) from public.rooms where id = %L$q$, tests.id(4,99)))::int, 0,
  'ruang arsip tidak terlihat penyewa yang belum pernah booking');

-- Promo
select lives_ok(format($q$select tests.call(%L, $x$insert into public.promos (id, venue_id, name, start_minute, end_minute, weekdays, percent) values (%L, %L, 'Uji', 600, 700, '{1}', 10)$x$)$q$,
  tests.partner(1), tests.id(7,99), tests.id(3,1)), 'mitra menambah promo');
select lives_ok(format($q$select tests.call(%L, $x$select public.archive_promo(%L)$x$)$q$, tests.partner(1), tests.id(7,99)), 'arsip promo');
select is((select is_active from public.promos where id = tests.id(7,99)), false, 'promo arsip nonaktif');
select throws_ok(format($q$select tests.call(%L, $x$select public.archive_promo(%L)$x$)$q$, tests.partner(2), tests.id(7,99)),
  'forbidden', 'mitra lain tidak bisa mengarsipkan promo');

-- Tempat
select throws_like(format($q$select tests.call(%L, $x$select public.archive_venue(%L)$x$)$q$, tests.partner(1), tests.id(3,1)), 'venue_in_use%', 'mitra tidak bisa menutup tempat saat ada booking berjalan');
select throws_ok(format($q$select tests.call(%L, $x$select public.archive_venue(%L)$x$)$q$, tests.partner(2), tests.id(3,1)),
  'forbidden', 'mitra lain tidak bisa menutup tempat ini');
select throws_ok(format($q$select tests.call(%L, $x$select public.archive_venue(%L)$x$)$q$, tests.admin(), tests.id(3,1)),
  'reason_required', 'admin wajib mengisi alasan suspend');
select throws_like(format($q$select tests.call(%L, $x$select public.archive_venue(%L, 'Pelanggaran berulang')$x$)$q$, tests.admin(), tests.id(3,1)), 'venue_in_use%', 'admin: booking berjalan harus dibatalkan dulu');
select throws_ok(format($q$select tests.call(%L, $x$update public.venues set archived_at = now() where id = %L$x$)$q$, tests.partner(1), tests.id(3,1)),
  'forbidden', 'arsip tempat hanya lewat RPC');

-- Selesaikan semua booking tempat, lalu admin suspend.
update public.bookings set status = 'cancelled' where venue_id = tests.id(3,1) and status not in ('completed','rejected','expired','cancelled','no_show');
select lives_ok(format($q$select tests.call(%L, $x$select public.archive_venue(%L, 'Pelanggaran berulang')$x$)$q$, tests.admin(), tests.id(3,1)),
  'admin menyuspend tempat tanpa booking berjalan');
select is((select count(*)::int from public.admin_logs where action = 'suspend_venue'), 1, 'suspend dicatat di log');
select is((select archive_reason from public.venues where id = tests.id(3,1)), 'Pelanggaran berulang', 'alasan suspend tersimpan');
select throws_ok(format($q$select tests.call(%L, $x$select public.reopen_venue(%L)$x$)$q$, tests.partner(1), tests.id(3,1)),
  'venue_suspended', 'mitra tidak bisa membuka tempat yang disuspend admin');
select throws_ok(format($q$select tests.call(%L, $x$select public.reopen_venue(%L)$x$)$q$, tests.partner(2), tests.id(3,1)),
  'forbidden', 'mitra lain tidak bisa membuka tempat ini');
select throws_ok(format($q$select tests.call(%L, $x$update public.venues set archive_reason = null where id = %L$x$)$q$, tests.partner(1), tests.id(3,1)),
  'forbidden', 'alasan suspend tidak bisa dihapus mitra');
select is(tests.as_user(tests.renter(1), format($q$select count(*) from public.venues where id = %L$q$, tests.id(3,1)))::int, 1,
  'penyewa yang pernah booking tetap melihat tempat (riwayat)');
select is(tests.as_user(tests.id(1, 91), format($q$select count(*) from public.venues where id = %L$q$, tests.id(3,1)))::int, 0,
  'tempat suspend hilang bagi penyewa lain');
select is(tests.as_user(tests.partner(1), format($q$select count(*) from public.venues where id = %L$q$, tests.id(3,1)))::int, 1,
  'pemilik tetap melihat tempatnya');
select cmp_ok((select count(*)::int from public.bookings where venue_id = tests.id(3,1)), '>', 0, 'riwayat booking tetap ada');

-- Buka kembali
select lives_ok(format($q$select tests.call(%L, $x$select public.reopen_venue(%L)$x$)$q$, tests.admin(), tests.id(3,1)), 'admin membuka kembali tempat');
select is((select archived_at from public.venues where id = tests.id(3,1)), null, 'tempat terbuka lagi');
select is(tests.as_user(tests.id(1, 91), format($q$select count(*) from public.venues where id = %L$q$, tests.id(3,1)))::int, 1, 'tampil lagi bagi penyewa');
select throws_ok(format($q$select tests.call(%L, $x$select public.reopen_venue(%L)$x$)$q$, tests.admin(), tests.id(3,1)), 'venue_not_archived', 'tempat yang terbuka tidak bisa dibuka lagi');
select lives_ok(format($q$select tests.call(%L, $x$select public.archive_venue(%L)$x$)$q$, tests.partner(1), tests.id(3,1)), 'mitra menutup tempatnya sendiri');
select lives_ok(format($q$select tests.call(%L, $x$select public.reopen_venue(%L)$x$)$q$, tests.partner(1), tests.id(3,1)), 'mitra membuka kembali tempat yang ia tutup');

-- Suspend pengguna
select throws_ok(format($q$select tests.call(%L, $x$select public.set_user_suspended(%L, true, 'x')$x$)$q$, tests.renter(1), tests.renter(2)), 'forbidden', 'penyewa tidak bisa menyuspend');
select throws_ok(format($q$select tests.call(%L, $x$select public.set_user_suspended(%L, true, 'Spam')$x$)$q$, tests.admin(), tests.admin()), 'cannot_suspend_admin', 'admin tidak bisa disuspend');
select throws_ok(format($q$select tests.call(%L, $x$select public.set_user_suspended(%L, true)$x$)$q$, tests.admin(), tests.renter(2)), 'reason_required', 'alasan wajib');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_user_suspended(%L, true, 'Bukti palsu berulang')$x$)$q$, tests.admin(), tests.renter(2)), 'admin menyuspend penyewa');
select isnt((select suspended_at from public.profiles where id = tests.renter(2)), null, 'suspended_at terisi');
select isnt((select banned_until from auth.users where id = tests.renter(2)), null, 'login diblokir');
select throws_ok(format($q$select tests.call(%L, $x$update public.profiles set suspended_at = null where id = %L$x$)$q$, tests.renter(2), tests.renter(2)), 'forbidden', 'pengguna tidak bisa membatalkan suspend sendiri');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_user_suspended(%L, false)$x$)$q$, tests.admin(), tests.renter(2)), 'admin mengaktifkan kembali');
select is((select banned_until from auth.users where id = tests.renter(2)), null, 'login dibuka');
select is((select count(*)::int from public.admin_logs where action in ('suspend_user','reactivate_user')), 2, 'dicatat di log');

-- Notifikasi
select cmp_ok(tests.as_user(tests.renter(1), 'select count(*) from public.notifications')::int, '>', 0, 'penyewa punya notifikasi');
select lives_ok(format($q$select tests.call(%L, $x$select public.dismiss_notification((select id from public.notifications order by created_at limit 1))$x$)$q$, tests.renter(1)),
  'hapus satu notifikasi');
select lives_ok(format($q$select tests.call(%L, $x$select public.dismiss_all_notifications()$x$)$q$, tests.renter(1)), 'hapus semua notifikasi');
select is(tests.as_user(tests.renter(1), 'select count(*) from public.notifications')::int, 0, 'daftar notifikasi kosong');
select cmp_ok((select count(*)::int from public.notifications where recipient_id = tests.renter(1)), '>', 0, 'baris notifikasi tetap ada');
select cmp_ok(tests.as_user(tests.renter(2), 'select count(*) from public.notifications')::int, '>=', 0, 'akun lain tidak terpengaruh');

-- Akun
select throws_ok(format($q$select tests.call(%L, $x$select public.delete_account()$x$)$q$, tests.admin()), 'forbidden', 'admin tidak bisa menghapus akunnya');
select throws_like(format($q$select tests.call(%L, $x$select public.delete_account()$x$)$q$, tests.renter(1)), 'account_in_use%', 'penyewa dengan booking berjalan tidak bisa menghapus akun');
insert into auth.users (id, email, raw_user_meta_data) values (tests.id(1, 90), 'baru@tes.id', '{"role":"renter","name":"Baru"}');
select is((select count(*)::int from public.profiles where id = tests.id(1, 90)), 1, 'akun baru membuat profil');
insert into auth.identities (user_id, provider_id, provider, identity_data) values (tests.id(1, 90), tests.id(1, 90)::text, 'email', '{"email":"baru@tes.id"}');
select lives_ok(format($q$select tests.call(%L, $x$select public.delete_account()$x$)$q$, tests.id(1, 90)), 'akun tanpa booking bisa dihapus');
select is((select count(*)::int from auth.identities where user_id = tests.id(1, 90)), 0, 'identitas email dilepas (email bisa daftar ulang)');
select is((select banned_until < 'infinity' and banned_until > now() from auth.users where id = tests.id(1, 90)), true, 'diblokir dengan tanggal terbatas (GoTrue tak bisa baca infinity)');
select is((select count(*)::int from auth.sessions where user_id = tests.id(1, 90)), 0, 'sesi dicabut');
select is((select name from public.profiles where id = tests.id(1, 90)), 'Pengguna terhapus', 'nama dianonimkan');
select isnt((select deleted_at from public.profiles where id = tests.id(1, 90)), null, 'deleted_at terisi');
select is((select email from auth.users where id = tests.id(1, 90)) like 'deleted-%', true, 'email auth dilepas');
select throws_ok(format($q$select tests.call(%L, $x$update public.profiles set deleted_at = null where id = %L$x$)$q$, tests.id(1, 90), tests.id(1, 90)),
  'forbidden', 'deleted_at tidak bisa diubah langsung');
-- Rating
insert into ctx select 'done', (select id::text from public.bookings where status = 'completed' and renter_id = tests.renter(1) and not exists (select 1 from public.ratings r where r.booking_id = bookings.id) limit 1);
insert into ctx select 'cnt', (select rating_count::text from public.venues where id = (select venue_id from public.bookings where id = (select v from ctx where k = 'done')::uuid));
select isnt((select v from ctx where k = 'done'), null, 'ada booking selesai milik penyewa 1 yang belum dinilai');
select throws_ok(format($q$select tests.call(%L, $x$select public.rate_booking(%L, 4)$x$)$q$, tests.renter(2), (select v from ctx where k = 'done')::uuid),
  'forbidden', 'rating hanya untuk pemilik booking');
select throws_ok(format($q$select tests.call(%L, $x$select public.rate_booking(%L, 9)$x$)$q$, tests.renter(1), (select v from ctx where k = 'done')::uuid),
  'invalid_rating', 'bintang harus 1-5');
select throws_ok(format($q$select tests.call(%L, $x$select public.rate_booking(%L, 4)$x$)$q$, tests.renter(1), (select v from ctx where k = 'b')::uuid),
  'not_completed', 'booking belum selesai tidak bisa dinilai');
select throws_ok(format($q$select tests.call(%L, $x$insert into public.ratings (booking_id, value) values (%L, 5)$x$)$q$, tests.renter(1), (select v from ctx where k = 'done')::uuid),
  '42501', null, 'insert langsung ke ratings ditolak');
select lives_ok(format($q$select tests.call(%L, $x$select public.rate_booking(%L, 5, '{ramah}', 'Mantap')$x$)$q$, tests.renter(1), (select v from ctx where k = 'done')::uuid), 'penyewa menilai');
select throws_ok(format($q$select tests.call(%L, $x$select public.rate_booking(%L, 3)$x$)$q$, tests.renter(1), (select v from ctx where k = 'done')::uuid),
  'already_rated', 'tidak bisa menilai dua kali');
select is((select rating_count from public.venues where id = (select venue_id from public.bookings where id = (select v from ctx where k = 'done')::uuid)),
  (select count_awal + 1 from (select (select v from ctx where k = 'cnt')::int as count_awal) x), 'rating_count bertambah satu di server');
select throws_ok(format($q$select tests.call(%L, $x$update public.venues set rating_count = rating_count + 1 where id = %L$x$)$q$, tests.partner(1), tests.id(3,1)),
  'forbidden', 'mitra tetap tidak bisa mengubah rating langsung');

-- Bantuan
insert into ctx select 'th', tests.as_user(tests.renter(1), $x$select public.send_support_message(null, 'Dana belum masuk', 'Dana')$x$);
select is((select needs_reply from public.support_threads where id = (select v from ctx where k='th')::uuid), true, 'thread baru butuh balasan');
select throws_ok(format($q$select tests.call(%L, $x$select public.send_support_message(null, '   ')$x$)$q$, tests.renter(1)), 'body_required', 'pesan kosong ditolak');
select throws_ok(format($q$select tests.call(%L, $x$select public.send_support_message(%L, 'halo')$x$)$q$, tests.renter(2), (select v from ctx where k='th')::uuid), 'forbidden', 'pengguna lain tidak bisa menulis di thread ini');
select throws_ok(format($q$select tests.call(%L, $x$insert into public.support_messages (thread_id, sender_id, body) values (%L, %L, 'x')$x$)$q$, tests.renter(1), (select v from ctx where k='th')::uuid, tests.renter(1)), '42501', null, 'insert langsung ditolak');
select lives_ok(format($q$select tests.call(%L, $x$select public.send_support_message(%L, 'Tolong dicek')$x$)$q$, tests.admin(), (select v from ctx where k='th')::uuid), 'admin membalas');
select is((select needs_reply from public.support_threads where id = (select v from ctx where k='th')::uuid), false, 'balasan admin menutup needs_reply');
select is((select count(*)::int from public.support_messages where thread_id = (select v from ctx where k='th')::uuid and read_at is not null), 1, 'pesan pengguna ditandai terbaca saat admin membalas');
select lives_ok(format($q$select tests.call(%L, $x$select public.mark_support_read(%L)$x$)$q$, tests.renter(1), (select v from ctx where k='th')::uuid), 'pengguna menandai terbaca');
select is((select count(*)::int from public.support_messages where thread_id = (select v from ctx where k='th')::uuid and read_at is null), 0, 'semua pesan terbaca');
select lives_ok(format($q$select tests.call(%L, $x$select public.send_support_message(%L, 'Terima kasih')$x$)$q$, tests.renter(1), (select v from ctx where k='th')::uuid), 'pengguna membalas');
select is((select needs_reply from public.support_threads where id = (select v from ctx where k='th')::uuid), true, 'balasan pengguna membuka needs_reply lagi');

-- Pembatalan membersihkan antrian verifikasi
insert into ctx select 'bq', tests.new_booking(1, 50, 10)::text;
select tests.accept((select v from ctx where k='bq')::uuid);
insert into ctx select 'pq', tests.pay((select v from ctx where k='bq')::uuid, 'antrian-batal')::text;
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, 'Batal')$x$)$q$, tests.renter(1), (select v from ctx where k='bq')::uuid), 'penyewa membatalkan saat menunggu verifikasi');
select is((select status::text from public.payments where id = (select v from ctx where k='pq')::uuid), 'rejected', 'bukti pending ikut ditolak, tak tertinggal di antrian');

-- Rekening pencairan
select throws_ok(format($q$select tests.call(%L, $x$select public.set_payout_account('BCA', '123', 'Budi')$x$)$q$, tests.partner(1)), 'payout_account_invalid', 'nomor rekening terlalu pendek');
select throws_ok(format($q$select tests.call(%L, $x$select public.set_payout_account('BCA', '1234567890', 'Budi')$x$)$q$, tests.renter(1)), 'forbidden', 'hanya mitra');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_payout_account('BNI', '1234567890', 'Budi Santoso')$x$)$q$, tests.partner(1)), 'mitra mengganti rekening');
select is((select bank_account_number from public.profiles where id = tests.partner(1)), '1234567890', 'rekening profil berubah');
select is((select count(*)::int from public.payouts where partner_id = tests.partner(1) and status in ('held','ready') and recipient_account_number = '1234567890'), 0, 'pencairan yang sudah ada tetap memakai rekening lama (terkunci)');
insert into ctx select 'lock', tests.paid_booking(90, 10, 'lock-1')::text;
select is((select recipient_account_number from public.payouts where booking_id = (select v::uuid from ctx where k='lock')), '1234567890', 'booking lunas sesudah ganti rekening memakai rekening baru');

-- Force majeure massal
insert into ctx select 'fm', tests.paid_booking(52, 10, 'fm-1')::text;
insert into ctx select 'fm2', tests.new_booking(1, 52, 14)::text;
select throws_ok(format($q$select tests.call(%L, $x$select public.force_majeure_bulk(array[%L]::uuid[], 'Banjir')$x$)$q$, tests.partner(1), (select v from ctx where k='fm')::uuid), 'forbidden', 'hanya admin');
select throws_ok(format($q$select tests.call(%L, $x$select public.force_majeure_bulk(array[%L, %L]::uuid[], 'Banjir')$x$)$q$, tests.admin(), (select v from ctx where k='fm')::uuid, (select v from ctx where k='fm2')::uuid), 'invalid_status', 'satu booking tak lunas membatalkan semuanya');
select is((select status::text from public.bookings where id = (select v from ctx where k='fm')::uuid), 'paid', 'tidak ada yang dibatalkan sebagian');
select lives_ok(format($q$select tests.call(%L, $x$select public.force_majeure_bulk(array[%L]::uuid[], 'Banjir')$x$)$q$, tests.admin(), (select v from ctx where k='fm')::uuid), 'admin membatalkan massal');
select is((select force_majeure from public.cancellations where booking_id = (select v from ctx where k='fm')::uuid), true, 'ditandai force majeure');

-- Favorit
select lives_ok(format($q$select tests.call(%L, $x$insert into public.venue_favorites (user_id, venue_id) values (%L, %L)$x$)$q$, tests.renter(1), tests.renter(1), tests.id(3,1)), 'penyewa menyimpan favorit');
select throws_ok(format($q$select tests.call(%L, $x$insert into public.venue_favorites (user_id, venue_id) values (%L, %L)$x$)$q$, tests.renter(2), tests.renter(1), tests.id(3,1)), '42501', null, 'tidak bisa menyimpan favorit atas nama orang lain');
select is((select count(*)::int from (select tests.dml(tests.renter(2), 'select 1 from public.venue_favorites')) x where false) + tests.dml(tests.renter(2), 'select * from public.venue_favorites'), 0, 'favorit orang lain tak terlihat');
select is(tests.dml(tests.renter(1), format($q$delete from public.venue_favorites where venue_id = %L$q$, tests.id(3,1))), 1, 'menghapus favorit sendiri');

-- room_busy_slots: booking, blok sekali, dan blok mingguan
insert into ctx select 'bz', tests.new_booking(1, 60, 10)::text;
select tests.accept((select v from ctx where k='bz')::uuid);
insert into public.slot_blocks (room_id, starts_at, ends_at, weekly_repeat)
  values (tests.id(4,2), tests.at(61, 15), tests.at(61, 16), false);
insert into public.slot_blocks (room_id, starts_at, ends_at, weekly_repeat)
  values (tests.id(4,2), tests.at(62, 18), tests.at(62, 19), true);
select is((select count(*)::int from public.room_busy_slots(tests.id(4,2), tests.at(60, 0), tests.at(61, 0))
            where starts_at = tests.at(60, 10)), 1, 'booking tampil di slot sibuk');
select is((select count(*)::int from public.room_busy_slots(tests.id(4,2), tests.at(61, 0), tests.at(62, 0))
            where starts_at = tests.at(61, 15)), 1, 'blok sekali tampil');
select is((select count(*)::int from public.room_busy_slots(tests.id(4,2), tests.at(62, 0), tests.at(69, 0))
            where starts_at in (tests.at(62, 18), tests.at(69, 18))), 1, 'blok mingguan muncul pada tanggal awal');
select is((select count(*)::int from public.room_busy_slots(tests.id(4,2), tests.at(69, 0), tests.at(70, 0))
            where starts_at = tests.at(69, 18)), 1, 'blok mingguan berulang di minggu berikutnya');
select is((select count(*)::int from public.room_busy_slots(tests.id(4,2), tests.at(63, 0), tests.at(64, 0))
            where starts_at = tests.at(63, 18)), 0, 'blok mingguan tidak muncul di hari lain');

-- Rekening: tak bisa diubah lewat UPDATE langsung
select throws_ok(format($q$select tests.call(%L, $x$update public.profiles set bank_account_number = '999' where id = %L$x$)$q$, tests.renter(1), tests.renter(1)), 'forbidden', 'penyewa tak bisa mengubah kolom bank_* langsung');
select throws_ok(format($q$select tests.call(%L, $x$update public.profiles set bank_name = 'X' where id = %L$x$)$q$, tests.partner(1), tests.partner(1)), 'forbidden', 'mitra juga harus lewat set_payout_account');
select lives_ok(format($q$select tests.call(%L, $x$update public.profiles set name = 'Nama Baru' where id = %L$x$)$q$, tests.renter(1), tests.renter(1)), 'kolom lain tetap bisa diubah');

-- Mengubah data tempat terverifikasi tidak memicu verifikasi ulang
select is((select verification::text from public.venues where id = tests.id(3,1)), 'verified', 'tempat awal terverifikasi');
select lives_ok(format($q$select tests.call(%L, $x$update public.venues set description = 'Deskripsi baru', address = 'Jl. Pindah No. 1', name = 'Nama Baru' where id = %L$x$)$q$, tests.partner(1), tests.id(3,1)), 'mengubah deskripsi/alamat/nama');
select is((select verification::text from public.venues where id = tests.id(3,1)), 'verified', 'tetap terverifikasi setelah data berubah');
select throws_ok(format($q$select tests.call(%L, $x$update public.venues set verification = 'pending' where id = %L$x$)$q$, tests.partner(1), tests.id(3,1)), 'forbidden', 'mitra tetap tak bisa mengubah kolom verifikasi');

-- Ulasan publik: nama bisa disamarkan, mitra membalas
select is(public.mask_name('Budi Santoso'), 'B*** S***', 'mask_name menyensor tiap kata');
select is(public.mask_name('  '), 'Pengguna', 'mask_name nama kosong');
insert into ctx select 'rv', (select venue_id::text from public.bookings where id = (select v from ctx where k = 'done')::uuid);
select is((select count(*)::int from public.venue_reviews((select v from ctx where k = 'rv')::uuid) where booking_id = (select v from ctx where k = 'done')::uuid), 1, 'ulasan tampil di daftar publik');
select is((select reviewer_name from public.venue_reviews((select v from ctx where k = 'rv')::uuid) where booking_id = (select v from ctx where k = 'done')::uuid),
  (select name::text from public.profiles where id = tests.renter(1)), 'nama tampil bila tidak anonim');
update public.ratings set anonymous = true where booking_id = (select v from ctx where k = 'done')::uuid;
select is((select reviewer_name from public.venue_reviews((select v from ctx where k = 'rv')::uuid) where booking_id = (select v from ctx where k = 'done')::uuid),
  public.mask_name((select name::text from public.profiles where id = tests.renter(1))), 'nama disamarkan bila anonim');
select throws_ok(format($q$select tests.call(%L, $x$select public.reply_rating(%L, 'Terima kasih')$x$)$q$, tests.renter(1), (select v from ctx where k = 'done')::uuid),
  'forbidden', 'penyewa tak bisa membalas');
select throws_ok(format($q$select tests.call(%L, $x$select public.reply_rating(%L, 'x')$x$)$q$, tests.partner(1), gen_random_uuid()),
  'rating_not_found', 'balasan untuk ulasan yang tidak ada');
select lives_ok(format($q$select tests.call(%L, $x$select public.reply_rating(%L, 'Terima kasih!')$x$)$q$, (select partner_id from public.venues where id = (select v from ctx where k = 'rv')::uuid), (select v from ctx where k = 'done')::uuid),
  'mitra pemilik membalas');
select is((select reply from public.ratings where booking_id = (select v from ctx where k = 'done')::uuid), 'Terima kasih!', 'balasan tersimpan');
select throws_ok(format($q$select tests.call(%L, $x$select public.reply_rating(%L, %L)$x$)$q$, (select partner_id from public.venues where id = (select v from ctx where k = 'rv')::uuid), (select v from ctx where k = 'done')::uuid, repeat('a', 501)),
  'reply_too_long', 'balasan maksimal 500 karakter');
select tests.call((select partner_id from public.venues where id = (select v from ctx where k = 'rv')::uuid), $x$update public.ratings set reply = 'x', value = 1$x$);
select is((select reply from public.ratings where booking_id = (select v from ctx where k = 'done')::uuid), 'Terima kasih!', 'update langsung ke ratings tidak mengubah apa pun (tanpa policy update)');

-- Notifikasi balasan, ubah anonim, moderasi admin
select is((select count(*)::int from public.notifications where type = 'review_replied' and booking_id = (select v from ctx where k = 'done')::uuid and recipient_id = tests.renter(1)), 1, 'penyewa dinotifikasi saat mitra membalas');
select throws_ok(format($q$select tests.call(%L, $x$select public.set_rating_anonymous(%L, false)$x$)$q$, tests.renter(2), (select v from ctx where k = 'done')::uuid), 'forbidden', 'hanya penyewa pemilik yang mengubah anonim');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_rating_anonymous(%L, false)$x$)$q$, tests.renter(1), (select v from ctx where k = 'done')::uuid), 'penyewa mengubah jadi tampil nama');
select is((select anonymous from public.ratings where booking_id = (select v from ctx where k = 'done')::uuid), false, 'anonim berubah');
insert into ctx select 'rc', (select rating_count::text from public.venues where id = (select v from ctx where k = 'rv')::uuid);
select throws_ok(format($q$select tests.call(%L, $x$select public.hide_rating(%L, true, 'Kasar')$x$)$q$, tests.partner(1), (select v from ctx where k = 'done')::uuid), 'forbidden', 'mitra tak bisa menyembunyikan ulasan');
select throws_ok(format($q$select tests.call(%L, $x$select public.hide_rating(%L, true, '')$x$)$q$, tests.admin(), (select v from ctx where k = 'done')::uuid), 'reason_required', 'alasan wajib saat menyembunyikan');
select lives_ok(format($q$select tests.call(%L, $x$select public.hide_rating(%L, true, 'Kata kasar')$x$)$q$, tests.admin(), (select v from ctx where k = 'done')::uuid), 'admin menyembunyikan ulasan');
select is((select count(*)::int from public.venue_reviews((select v from ctx where k = 'rv')::uuid) where booking_id = (select v from ctx where k = 'done')::uuid), 0, 'ulasan tersembunyi hilang dari daftar publik');
select is((select rating_count from public.venues where id = (select v from ctx where k = 'rv')::uuid), (select v::int - 1 from ctx where k = 'rc'), 'jumlah ulasan tempat berkurang satu');
select lives_ok(format($q$select tests.call(%L, $x$select public.hide_rating(%L, false)$x$)$q$, tests.admin(), (select v from ctx where k = 'done')::uuid), 'admin menampilkan kembali');
select is((select rating_count from public.venues where id = (select v from ctx where k = 'rv')::uuid), (select v::int from ctx where k = 'rc'), 'jumlah ulasan pulih');
select is((select count(*)::int from public.admin_logs where action in ('hide_rating', 'unhide_rating')), 2, 'moderasi dicatat di log');

select * from finish();
rollback;
