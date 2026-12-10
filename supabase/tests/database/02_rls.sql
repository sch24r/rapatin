-- Matriks RLS lintas peran + batasan langsung ke tabel.
select * from no_plan();

-- Booking
select is(tests.as_user(tests.renter(1), 'select count(*) from public.bookings where renter_id <> tests.renter(1)')::int, 0, 'penyewa tidak melihat booking orang lain');
select is(tests.as_user(tests.renter(1), 'select count(*) from public.bookings')::int,
  (select count(*)::int from public.bookings where renter_id = tests.renter(1)), 'penyewa melihat semua bookingnya');
select is(tests.as_user(tests.partner(1), 'select count(*) from public.bookings where venue_id <> tests.id(3,1)')::int, 0, 'mitra hanya booking tempatnya');
select is(tests.as_user(tests.admin(), 'select count(*) from public.bookings')::int, 16, 'admin melihat semua');
select throws_ok(format($q$select tests.call(%L, $x$insert into public.bookings (code, renter_id, organization_id, room_id, venue_id, event_name, starts_at, ends_at, guest_count, room_fee, min_order_total, total_amount, response_deadline) values ('RPT-9999', %L, %L, %L, %L, 'x', now(), now(), 1, 25000, 0, 25000, now())$x$)$q$,
  tests.renter(1), tests.renter(1), tests.id(2,1), tests.id(4,2), tests.id(3,1)), '42501', null, 'insert langsung ke bookings ditolak (hanya RPC)');
select is(tests.dml(tests.renter(1), $q$update public.bookings set status = 'paid'$q$), 0, 'update langsung bookings tidak berpengaruh');
select is(tests.dml(tests.partner(1), $q$update public.bookings set total_amount = 1$q$), 0, 'mitra tidak bisa mengubah booking langsung');

-- Uang
select is(tests.as_user(tests.renter(1), 'select count(*) from public.payments where booking_id not in (select id from public.bookings where renter_id = tests.renter(1))')::int, 0, 'penyewa hanya bukti bayarnya');
select is(tests.as_user(tests.partner(1), 'select count(*) from public.payments')::int, 0, 'mitra tidak melihat bukti bayar');
select cmp_ok(tests.as_user(tests.admin(), 'select count(*) from public.payments')::int, '>', 0, 'admin melihat bukti bayar');
select is(tests.as_user(tests.renter(1), 'select count(*) from public.payouts')::int, 0, 'penyewa tidak melihat payout');
select is(tests.as_user(tests.partner(1), 'select count(*) from public.payouts where partner_id <> tests.partner(1)')::int, 0, 'mitra hanya payout miliknya');
select is(tests.dml(tests.partner(1), $q$update public.payouts set status = 'paid'$q$), 0, 'mitra tidak bisa mencairkan sendiri');

-- Kontak kafe tersembunyi sampai lunas
select is(tests.as_user(tests.renter(2), 'select count(*) from public.venue_contacts where venue_id = tests.id(3,1)')::int, 0, 'penyewa tanpa booking lunas: kontak tersembunyi');
select is(tests.as_user(tests.renter(3), 'select count(*) from public.venue_contacts where venue_id = tests.id(3,1)')::int, 0, 'booking belum lunas: kontak tersembunyi');
select is(tests.as_user(tests.renter(1), 'select count(*) from public.venue_contacts where venue_id = tests.id(3,1)')::int, 1, 'booking lunas: kontak terbuka');
select is(tests.as_user(tests.partner(1), 'select count(*) from public.venue_contacts where venue_id = tests.id(3,1)')::int, 1, 'mitra pemilik melihat kontaknya');
select is(tests.as_user(tests.partner(2), 'select count(*) from public.venue_contacts where venue_id = tests.id(3,1)')::int, 0, 'mitra lain tidak melihat');

-- Profil & peran
select is(tests.as_user(tests.renter(1), 'select count(*) from public.profiles')::int, 1, 'penyewa hanya profilnya sendiri');
select is(tests.as_user(tests.admin(), 'select count(*) from public.profiles')::int, 10, 'admin melihat semua profil');
select throws_ok(format($q$select tests.call(%L, $x$update public.profiles set role = 'admin' where id = %L$x$)$q$, tests.renter(1), tests.renter(1)), 'role_immutable', 'peran tidak bisa diubah');
select lives_ok(format($q$select tests.call(%L, $x$update public.profiles set name = 'Alden P.' where id = %L$x$)$q$, tests.renter(1), tests.renter(1)), 'ubah nama sendiri');
select is(tests.as_user(tests.partner(1), $q$select count(*) from public.profiles where role = 'renter'$q$)::int,
  (select count(distinct b.renter_id)::int from public.bookings b where b.venue_id = tests.id(3,1)), 'mitra hanya melihat penyewa yang booking di tempatnya');

-- Pengaturan pembayaran
select is(tests.as_user(tests.renter(1), 'select count(*) from public.payment_settings')::int, 0, 'penyewa tidak membaca tabel payment_settings');
select isnt(tests.as_user(tests.renter(1), 'select qris_emv from public.get_qris()'), null, 'penyewa membaca QRIS lewat get_qris()');
select is(tests.as_user(tests.admin(), 'select count(*) from public.payment_settings')::int, 1, 'admin membaca payment_settings');

-- Notifikasi
select is(tests.as_user(tests.renter(1), 'select count(*) from public.notifications where recipient_id <> tests.renter(1)')::int, 0, 'hanya notifikasi sendiri');
select throws_ok(format($q$select tests.call(%L, $x$insert into public.notifications (recipient_id, type, title) values (%L, 'booking_paid', 'palsu')$x$)$q$, tests.renter(1), tests.renter(1)), '42501', null, 'penyewa tidak bisa membuat notifikasi');
select throws_ok(format($q$select tests.call(%L, $x$select public.notify_user(%L, 'booking_paid', 'x', 'y')$x$)$q$, tests.renter(1), tests.renter(1)), '42501', null, 'notify_user tidak bisa dipanggil klien');
select lives_ok(format($q$select tests.call(%L, $x$select public.mark_all_notifications_read()$x$)$q$, tests.renter(1)), 'tandai semua dibaca');
select is(tests.as_user(tests.renter(1), 'select count(*) from public.notifications where read_at is null')::int, 0, 'semua terbaca');
select is((select count(*)::int from public.notifications where recipient_id = tests.partner(1) and read_at is null) > 0, true, 'notifikasi orang lain tak tersentuh');

-- Tempat & verifikasi
select is(tests.as_user(tests.renter(1), 'select count(*) from public.venues')::int, 4, 'penyewa hanya melihat tempat terverifikasi');
select is(tests.as_user(tests.partner(5), 'select count(*) from public.venues')::int, 5, 'mitra melihat tempat terverifikasi + miliknya');
select is(tests.as_user(tests.admin(), 'select count(*) from public.venues')::int, 5, 'admin melihat semua tempat');
select throws_ok(format($q$select tests.call(%L, $x$update public.venues set verification = 'verified' where partner_id = %L$x$)$q$, tests.partner(5), tests.partner(5)), 'forbidden', 'mitra tidak bisa memverifikasi sendiri');
select throws_ok(format($q$select tests.call(%L, $x$select public.verify_venue(%L, true)$x$)$q$, tests.partner(5), tests.id(3,5)), 'forbidden', 'verify_venue hanya admin');
select lives_ok(format($q$select tests.call(%L, $x$select public.verify_venue(%L, true)$x$)$q$, tests.admin(), tests.id(3,5)), 'admin menyetujui tempat');
select is(tests.as_user(tests.renter(1), 'select count(*) from public.venues')::int, 5, 'tempat baru tayang untuk penyewa');
select is(tests.dml(tests.partner(1), $q$update public.venues set name = 'Curang' where id = tests.id(3,2)$q$), 0, 'mitra tidak bisa mengubah tempat lain');

-- Blokir slot tak boleh menimpa booking
select throws_ok(format($q$select tests.call(%L, $x$insert into public.slot_blocks (room_id, starts_at, ends_at) select room_id, starts_at, ends_at from public.bookings where status = 'paid' and venue_id = %L limit 1$x$)$q$, tests.partner(1), tests.id(3,1)), 'slot_has_booking', 'blokir di atas booking ditolak');

-- Log admin
select is(tests.as_user(tests.renter(1), 'select count(*) from public.admin_logs')::int, 0, 'penyewa tak melihat log admin');
select cmp_ok(tests.as_user(tests.admin(), 'select count(*) from public.admin_logs')::int, '>=', 1, 'aksi admin tercatat');

-- anon tidak punya akses
select throws_ok($q$set local role anon; select count(*) from public.bookings$q$, '42501', null, 'anon tidak bisa membaca bookings');
reset role;

-- Constraint database langsung
select throws_ok(format($q$insert into public.bookings (code, renter_id, organization_id, room_id, venue_id, event_name, starts_at, ends_at, guest_count, room_fee, min_order_total, total_amount, response_deadline, status)
  select 'RPT-8888', renter_id, organization_id, room_id, venue_id, 'dobel', starts_at, ends_at, 5, 25000, 0, 25000, now(), 'paid' from public.bookings where status = 'paid' limit 1$q$), '23P01', null, 'exclusion constraint mencegah double booking');

-- Storage
select lives_ok(format($q$select tests.call(%L, $x$insert into storage.objects (bucket_id, name) values ('payment-proofs', %L)$x$)$q$, tests.renter(1), tests.renter(1)::text || '/a.jpg'), 'unggah bukti ke folder sendiri');
select throws_ok(format($q$select tests.call(%L, $x$insert into storage.objects (bucket_id, name) values ('payment-proofs', %L)$x$)$q$, tests.renter(1), tests.renter(2)::text || '/a.jpg'), '42501', null, 'unggah ke folder orang lain ditolak');
insert into storage.objects (bucket_id, name) values ('payment-proofs', tests.renter(2)::text || '/b.jpg');
select is(tests.as_user(tests.renter(1), $q$select count(*) from storage.objects where bucket_id = 'payment-proofs' and name like '%/b.jpg'$q$)::int, 0, 'bukti orang lain tidak terbaca');
select is(tests.as_user(tests.admin(), $q$select count(*) from storage.objects where bucket_id = 'payment-proofs'$q$)::int, 2, 'admin membaca semua bukti');
select is(tests.as_user(tests.partner(1), $q$select count(*) from storage.objects where bucket_id = 'payment-proofs'$q$)::int, 0, 'mitra tidak membaca bukti bayar');

select * from finish();
rollback;
