-- Harga ruang minimum = platform_settings.min_room_rate (20.000); booking di bawahnya ditolak (payout tak negatif).
select * from no_plan();

-- Ruang baru di bawah minimum ditolak; tepat minimum diterima.
select throws_ok(format($q$select tests.call(%L, $x$insert into public.rooms (id, venue_id, name, capacity_min, capacity_max, hourly_rate) values (%L, %L, 'Murah', 2, 10, 19999)$x$)$q$,
  tests.partner(1), tests.id(4,98), tests.id(3,1)), 'min_rate', 'ruang baru < 20.000 ditolak');
select lives_ok(format($q$select tests.call(%L, $x$insert into public.rooms (id, venue_id, name, capacity_min, capacity_max, hourly_rate, min_order_per_person) values (%L, %L, 'Pas', 2, 10, 20000, 10000)$x$)$q$,
  tests.partner(1), tests.id(4,98), tests.id(3,1)), 'ruang baru = 20.000 diterima');

-- Mengubah tarif ke bawah minimum ditolak; mengubah kolom lain pada ruang lama (tarif tak berubah) tetap boleh.
select throws_ok(format($q$select tests.call(%L, $x$update public.rooms set hourly_rate = 100 where id = %L$x$)$q$,
  tests.partner(1), tests.id(4,98)), 'min_rate', 'tarif diubah ke < 20.000 ditolak');
select is(tests.dml(tests.partner(1), format($q$update public.rooms set name = 'Reguler 2' where id = %L$q$, tests.id(4,1))), 1,
  'ruang lama tetap bisa diedit (tarif tak berubah)');

-- Booking dengan gross di bawah minimum ditolak (tarif lama 0 + tanpa min order).
select set_config('request.jwt.claim.sub', '', true);  -- sesi admin SQL: tak terkena guard
update public.rooms set hourly_rate = 4000, min_order_per_person = 0 where id = tests.id(4,98);
select throws_ok(format($q$select tests.call(%L, $x$select public.create_booking(%L, %L, tests.at(41,10), tests.at(41,12), 5, 'Murah', null, true)$x$)$q$,
  tests.renter(1), tests.id(2,1), tests.id(4,98)), 'below_minimum', 'booking dengan gross < 20.000 ditolak');

-- Booking normal tetap jalan (VIP King Kong, tarif seed).
select lives_ok(format($q$select tests.call(%L, $x$select public.create_booking(%L, %L, tests.at(42,10), tests.at(42,12), 12, 'Normal', null, true)$x$)$q$,
  tests.renter(1), tests.id(2,1), tests.id(4,2)), 'booking normal diterima');

-- Minimum order per orang minimal 10.000 (ruang baru atau diubah).
select throws_ok(format($q$select tests.call(%L, $x$insert into public.rooms (id, venue_id, name, capacity_min, capacity_max, hourly_rate, min_order_per_person) values (%L, %L, 'Order Murah', 2, 10, 20000, 9999)$x$)$q$,
  tests.partner(1), tests.id(4,97), tests.id(3,1)), 'min_order', 'order baru < 10.000 ditolak');
select lives_ok(format($q$select tests.call(%L, $x$insert into public.rooms (id, venue_id, name, capacity_min, capacity_max, hourly_rate, min_order_per_person) values (%L, %L, 'Order Pas', 2, 10, 20000, 10000)$x$)$q$,
  tests.partner(1), tests.id(4,97), tests.id(3,1)), 'order = 10.000 diterima');
select throws_ok(format($q$select tests.call(%L, $x$update public.rooms set min_order_per_person = 5000 where id = %L$x$)$q$,
  tests.partner(1), tests.id(4,97)), 'min_order', 'order diubah ke < 10.000 ditolak');

-- Fungsi trigger tak bisa dipanggil lewat API.
select ok(not has_function_privilege('authenticated', 'public.guard_room_rate()', 'execute'), 'guard_room_rate tak terbuka');
select ok(not has_function_privilege('authenticated', 'public.guard_booking_gross()', 'execute'), 'guard_booking_gross tak terbuka');
select * from finish();
rollback;
