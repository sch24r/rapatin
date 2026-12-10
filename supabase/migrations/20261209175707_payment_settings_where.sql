-- Supabase (PostgREST) menjalankan pg-safeupdate: UPDATE/DELETE tanpa WHERE
-- ditolak ("UPDATE requires a WHERE clause", SQLSTATE 21000), termasuk di dalam
-- fungsi. set_qris, clear_qris dan set_disbursement_account meng-UPDATE baris
-- tunggal payment_settings tanpa WHERE, jadi simpan/hapus QRIS dan simpan
-- rekening transfer keluar selalu gagal di produksi. Tabel ini satu baris
-- (id boolean primary key check (id)), jadi `where id` memilih baris itu.
create or replace function public.set_qris(p_emv text)
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare
  v_emv text := btrim(replace(replace(coalesce(p_emv, ''), E'\r', ''), E'\n', ''));
  v_err text;
  v_nmid text;
  v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  v_err := public.qris_validate_static(v_emv);
  if v_err is not null then raise exception 'invalid_qris: %', v_err; end if;
  -- NMID: sub-tag 02 berawalan ID di template merchant (tag 26–51).
  select (select s.value from public.qris_tlv(t.value) s where s.tag = '02' and s.value like 'ID%' limit 1)
    into v_nmid
  from public.qris_tlv(v_emv) t
  where t.tag::integer between 26 and 51 and t.value ~ '^\d{2}\d{2}'
  limit 1;
  update public.payment_settings set
    qris_emv = v_emv,
    merchant_name = (select value from public.qris_tlv(v_emv) where tag = '59'),
    nmid = v_nmid, updated_by = (select auth.uid()), updated_at = now()
  where id
  returning * into v_row;
  perform public.log_admin('set_qris', 'payment_settings', 'singleton');
  return v_row;
end $$;

create or replace function public.clear_qris()
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.payment_settings set qris_emv = null, merchant_name = null, nmid = null,
    updated_by = (select auth.uid()), updated_at = now()
  where id
  returning * into v_row;
  perform public.log_admin('clear_qris', 'payment_settings', 'singleton');
  return v_row;
end $$;

create or replace function public.set_disbursement_account(p_bank text, p_account_number text, p_account_name text)
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.payment_settings set disbursement_bank = p_bank,
    disbursement_account_number = p_account_number, disbursement_account_name = p_account_name,
    updated_by = (select auth.uid()), updated_at = now()
  where id
  returning * into v_row;
  perform public.log_admin('set_disbursement_account', 'payment_settings', 'singleton');
  return v_row;
end $$;
