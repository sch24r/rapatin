-- Rating tempat dihitung dari baris `ratings` yang tampil (hidden_at null),
-- bukan angka bawaan seed. Tempat tanpa ulasan: rating 0 & rating_count 0 (UI: "Baru").
create function public.recompute_venue_rating(p_venue_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform set_config('app.venue_stats', 'on', true);
  update public.venues v set
    rating = coalesce((select round(avg(r.value)::numeric, 1)
                       from public.ratings r join public.bookings b on b.id = r.booking_id
                       where b.venue_id = v.id and r.hidden_at is null), 0),
    rating_count = (select count(*) from public.ratings r join public.bookings b on b.id = r.booking_id
                    where b.venue_id = v.id and r.hidden_at is null)
  where v.id = p_venue_id;
  perform set_config('app.venue_stats', 'off', true);
end $$;
revoke execute on function public.recompute_venue_rating(uuid) from public, anon, authenticated;

create function public.ratings_sync_venue()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform public.recompute_venue_rating((select venue_id from public.bookings where id = new.booking_id));
  return null;
end $$;
revoke execute on function public.ratings_sync_venue() from public, anon, authenticated;

create trigger ratings_sync_venue
after insert or update of value, hidden_at on public.ratings
for each row execute function public.ratings_sync_venue();

-- rate_booking & hide_rating tak lagi mengubah venues langsung; trigger yang menghitung.
create or replace function public.rate_booking(
  p_booking_id uuid, p_value integer, p_labels text[] default '{}', p_comment text default null,
  p_anonymous boolean default false
) returns public.ratings
language plpgsql security definer set search_path = ''
as $$
declare v_b public.bookings; v_r public.ratings;
begin
  select * into v_b from public.bookings where id = p_booking_id;
  if not found then raise exception 'booking_not_found'; end if;
  if v_b.renter_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  if v_b.status <> 'completed' then raise exception 'not_completed'; end if;
  if p_value is null or p_value not between 1 and 5 then raise exception 'invalid_rating'; end if;
  if exists (select 1 from public.ratings where booking_id = p_booking_id) then
    raise exception 'already_rated';
  end if;
  insert into public.ratings (booking_id, value, labels, comment, anonymous)
  values (p_booking_id, p_value, coalesce(p_labels, '{}'), nullif(btrim(coalesce(p_comment, '')), ''),
          coalesce(p_anonymous, false))
  returning * into v_r;
  return v_r;
end $$;

create or replace function public.hide_rating(p_booking_id uuid, p_hidden boolean, p_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_r public.ratings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_r from public.ratings where booking_id = p_booking_id;
  if not found then raise exception 'rating_not_found'; end if;
  if p_hidden and btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  if p_hidden = (v_r.hidden_at is not null) then return; end if;
  update public.ratings set
    hidden_at = case when p_hidden then now() end,
    hidden_reason = case when p_hidden then btrim(p_reason) end
  where booking_id = p_booking_id;
  perform public.log_admin(case when p_hidden then 'hide_rating' else 'unhide_rating' end,
    'ratings', p_booking_id::text, p_reason);
end $$;

-- Buang angka palsu: hitung ulang semua tempat dari ulasan yang ada.
do $$ declare v uuid; begin
  for v in select id from public.venues loop perform public.recompute_venue_rating(v); end loop;
end $$;
