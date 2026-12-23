-- Nama voucher (judul yang dilihat admin dan penyewa).
alter table public.vouchers
  add column name text not null check (char_length(btrim(name)) between 1 and 40);

drop function public.save_voucher(uuid, text, text, integer, integer, boolean, timestamptz, timestamptz, integer, integer, integer);

create function public.save_voucher(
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
declare v_row public.vouchers;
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
      where id = p_id returning * into v_row;
      if not found then raise exception 'voucher_not_found'; end if;
    end if;
  exception
    when unique_violation then raise exception 'voucher_code_taken';
    when check_violation or not_null_violation then raise exception 'voucher_invalid';
  end;
  perform public.log_admin('save_voucher', 'vouchers', v_row.id::text, v_row.code);
  return v_row;
end $$;

revoke execute on function public.save_voucher(uuid, text, text, text, integer, integer, boolean, timestamptz, timestamptz, integer, integer, integer)
  from public, anon;
grant execute on function public.save_voucher(uuid, text, text, text, integer, integer, boolean, timestamptz, timestamptz, integer, integer, integer)
  to authenticated;
