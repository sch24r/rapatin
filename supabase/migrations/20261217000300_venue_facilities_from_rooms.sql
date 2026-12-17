-- Fasilitas tempat = gabungan fasilitas ruang aktif yang belum diarsipkan (sama dengan
-- Venue.roomFacilities di aplikasi). Kolom venues.facilities tak lagi diisi manual.
create or replace function public.sync_venue_facilities(p_venue uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform set_config('rapatin.sync_facilities', '1', true);
  update public.venues v set facilities = coalesce((
    select array_agg(f order by f) from (
      select distinct unnest(r.facilities) as f from public.rooms r
      where r.venue_id = p_venue and r.is_active and r.archived_at is null) s), '{}')
  where v.id = p_venue and v.facilities is distinct from coalesce((
    select array_agg(f order by f) from (
      select distinct unnest(r.facilities) as f from public.rooms r
      where r.venue_id = p_venue and r.is_active and r.archived_at is null) s), '{}');
  perform set_config('rapatin.sync_facilities', '', true);
end $$;
revoke all on function public.sync_venue_facilities(uuid) from public, anon, authenticated;

create or replace function public.rooms_sync_venue_facilities()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op <> 'INSERT' then perform public.sync_venue_facilities(old.venue_id); end if;
  if tg_op <> 'DELETE' then perform public.sync_venue_facilities(new.venue_id); end if;
  return null;
end $$;
revoke all on function public.rooms_sync_venue_facilities() from public, anon, authenticated;

create trigger rooms_sync_venue_facilities
  after insert or update of facilities, is_active, archived_at, venue_id or delete on public.rooms
  for each row execute function public.rooms_sync_venue_facilities();

-- Kolom tak bisa diubah langsung dari klien; hanya lewat sinkronisasi di atas.
create or replace function public.venues_lock_facilities()
returns trigger language plpgsql as $$
begin
  if tg_op = 'INSERT' then new.facilities := '{}';
  elsif coalesce(current_setting('rapatin.sync_facilities', true), '') <> '1' then new.facilities := old.facilities; end if;
  return new;
end $$;
create trigger venues_lock_facilities
  before insert or update on public.venues
  for each row execute function public.venues_lock_facilities();

select public.sync_venue_facilities(id) from public.venues;
