-- Aturan harga ruang: sewa per jam minimal Rp20.000 dan minimum order per orang minimal
-- Rp10.000. Ditegakkan untuk pengguna login pada ruang baru atau nilai yang diubah
-- (ruang lama tidak diubah). Gross booking minimal ikut min_room_rate (Rp20.000).
alter table public.platform_settings
  add column min_order_per_person integer not null default 10000 check (min_order_per_person > 0);
alter table public.platform_settings alter column min_room_rate set default 20000;
update public.platform_settings set min_room_rate = 20000 where min_room_rate <> 20000;

create or replace function public.guard_room_rate()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null then
    if (tg_op = 'INSERT' or new.hourly_rate is distinct from old.hourly_rate)
       and new.hourly_rate < (select min_room_rate from public.platform_settings) then
      raise exception 'min_rate';
    end if;
    if (tg_op = 'INSERT' or new.min_order_per_person is distinct from old.min_order_per_person)
       and new.min_order_per_person < (select min_order_per_person from public.platform_settings) then
      raise exception 'min_order';
    end if;
  end if;
  return new;
end $$;

drop trigger rooms_guard_rate on public.rooms;
create trigger rooms_guard_rate
  before insert or update of hourly_rate, min_order_per_person on public.rooms
  for each row execute function public.guard_room_rate();
