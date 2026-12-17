-- Fasilitas tempat diturunkan dari ruang aktif; klien tak bisa menimpanya.
select * from no_plan();

select is((select facilities from public.venues where id = tests.id(3,1)),
  (select coalesce(array_agg(f order by f), '{}') from (
     select distinct unnest(facilities) f from public.rooms
     where venue_id = tests.id(3,1) and is_active and archived_at is null) s),
  'fasilitas tempat = gabungan fasilitas ruang aktif (dari seed)');

update public.rooms set facilities = '{}' where venue_id = tests.id(3,1);
select is((select facilities from public.venues where id = tests.id(3,1)), '{}'::public.facility[],
  'semua ruang tanpa fasilitas -> tempat kosong');

update public.rooms set facilities = '{wifi}' where id = tests.id(4,1);
select is((select facilities from public.venues where id = tests.id(3,1)), '{wifi}'::public.facility[],
  'ruang diubah -> tempat ikut');

update public.rooms set is_active = false where id = tests.id(4,1);
select is((select facilities from public.venues where id = tests.id(3,1)), '{}'::public.facility[],
  'ruang nonaktif tak dihitung');

update public.venues set facilities = '{air_conditioner,projector}' where id = tests.id(3,1);
select is((select facilities from public.venues where id = tests.id(3,1)), '{}'::public.facility[],
  'update langsung ke venues.facilities diabaikan');

select * from finish();
