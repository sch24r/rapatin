-- Voucher: hapus lunak, nama minimal 3 karakter dan unik.
-- Baris tidak pernah dibuang: booking lama merujuknya.
alter table public.vouchers
  add column deleted_at timestamptz,
  drop constraint vouchers_name_check,
  add constraint vouchers_name_check check (char_length(btrim(name)) between 3 and 40);

-- Nama boleh dipakai ulang setelah voucher dihapus; kode tidak (constraint lama).
create unique index vouchers_name_unique on public.vouchers (lower(btrim(name)))
  where deleted_at is null;

create or replace function public._voucher_check(v public.vouchers, p_uid uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if v.deleted_at is not null then raise exception 'voucher_not_found'; end if;
  if not v.active then raise exception 'voucher_inactive'; end if;
  if v.starts_at > now() then raise exception 'voucher_not_started'; end if;
  if v.ends_at <= now() then raise exception 'voucher_expired'; end if;
  -- Pengguna baru = belum pernah punya acara yang sampai selesai.
  if v.new_users_only and exists (
    select 1 from public.bookings where renter_id = p_uid and status = 'completed'
  ) then raise exception 'voucher_new_users_only'; end if;
end $$;

create or replace function public.save_voucher(
  p_id uuid,
  p_code text,
  p_name text,
  p_kind text,
  p_value integer,
  p_max_discount integer,
  p_new_users_only boolean,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_use_within_days integer,
  p_min_spend integer,
  p_quota integer
) returns public.vouchers
language plpgsql security definer set search_path = ''
as $$
declare
  v_row public.vouchers;
  v_constraint text;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  begin
    if p_id is null then
      insert into public.vouchers (code, name, kind, value, max_discount, new_users_only, starts_at, ends_at, use_within_days, min_spend, quota)
      values (upper(btrim(p_code)), btrim(p_name), p_kind, p_value, case when p_kind = 'percent' then p_max_discount end,
              p_new_users_only, p_starts_at, p_ends_at, p_use_within_days, p_min_spend, p_quota)
      returning * into v_row;
    else
      -- Kode tidak bisa diubah: sudah mungkin tersebar.
      update public.vouchers set name = btrim(p_name), kind = p_kind, value = p_value,
        max_discount = case when p_kind = 'percent' then p_max_discount end,
        new_users_only = p_new_users_only, starts_at = p_starts_at, ends_at = p_ends_at,
        use_within_days = p_use_within_days, min_spend = p_min_spend, quota = p_quota
      where id = p_id and deleted_at is null returning * into v_row;
      if not found then raise exception 'voucher_not_found'; end if;
    end if;
  exception
    when unique_violation then
      get stacked diagnostics v_constraint = constraint_name;
      if v_constraint = 'vouchers_name_unique' then raise exception 'voucher_name_taken'; end if;
      raise exception 'voucher_code_taken';
    when check_violation or not_null_violation then raise exception 'voucher_invalid';
  end;
  perform public.log_admin('save_voucher', 'vouchers', v_row.id::text, v_row.code);
  return v_row;
end $$;

create or replace function public.set_voucher_active(p_id uuid, p_active boolean)
returns public.vouchers
language plpgsql security definer set search_path = ''
as $$
declare v_row public.vouchers;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.vouchers set active = p_active where id = p_id and deleted_at is null returning * into v_row;
  if not found then raise exception 'voucher_not_found'; end if;
  perform public.log_admin(case when p_active then 'enable_voucher' else 'disable_voucher' end,
    'vouchers', v_row.id::text, v_row.code);
  return v_row;
end $$;

create function public.delete_voucher(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_code text;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.vouchers set deleted_at = now(), active = false
    where id = p_id and deleted_at is null returning code into v_code;
  if not found then raise exception 'voucher_not_found'; end if;
  perform public.log_admin('delete_voucher', 'vouchers', p_id::text, v_code);
end $$;

revoke execute on function public.delete_voucher(uuid) from public, anon;
grant execute on function public.delete_voucher(uuid) to authenticated;
