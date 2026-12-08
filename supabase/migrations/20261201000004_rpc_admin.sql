-- =====================================================================
-- 0004 — RPC admin, pengaturan pembayaran, notifikasi. Setara InMemoryBackend.
-- =====================================================================

create function public.mark_payouts_paid(
  p_payout_ids uuid[], p_reference text, p_sent_from_bank text, p_sent_from_account_name text
) returns integer
language plpgsql security definer set search_path = ''
as $$
declare v_count integer := 0; v_p public.payouts;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  if length(btrim(coalesce(p_reference, ''))) < 4 then raise exception 'reference_required'; end if;
  for v_p in select * from public.payouts where id = any (p_payout_ids) and status = 'ready' for update loop
    update public.payouts set status = 'paid', transfer_reference = btrim(p_reference),
      sent_from_bank = p_sent_from_bank, sent_from_account_name = p_sent_from_account_name,
      admin_id = (select auth.uid()), paid_at = now() where id = v_p.id;
    perform public.log_admin('pay_payout', 'payouts', v_p.id::text, p_reference);
    perform public.notify_user(v_p.partner_id, 'payout_paid', 'Dana dicairkan',
      'Pencairan sudah ditransfer (ref ' || btrim(p_reference) || ').', v_p.booking_id);
    v_count := v_count + 1;
  end loop;
  if v_count = 0 then raise exception 'nothing_to_pay'; end if;
  return v_count;
end $$;

create function public.set_qris(p_emv text)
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
  returning * into v_row;
  perform public.log_admin('set_qris', 'payment_settings', 'singleton');
  return v_row;
end $$;

create function public.clear_qris()
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.payment_settings set qris_emv = null, merchant_name = null, nmid = null,
    updated_by = (select auth.uid()), updated_at = now() returning * into v_row;
  perform public.log_admin('clear_qris', 'payment_settings', 'singleton');
  return v_row;
end $$;

create function public.set_disbursement_account(p_bank text, p_account_number text, p_account_name text)
returns public.payment_settings
language plpgsql security definer set search_path = ''
as $$
declare v_row public.payment_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  update public.payment_settings set disbursement_bank = p_bank,
    disbursement_account_number = p_account_number, disbursement_account_name = p_account_name
    returning * into v_row;
  perform public.log_admin('set_disbursement_account', 'payment_settings', 'singleton');
  return v_row;
end $$;

create function public.verify_venue(p_venue_id uuid, p_approve boolean, p_note text default null)
returns public.venues
language plpgsql security definer set search_path = ''
as $$
declare v_v public.venues;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_v from public.venues where id = p_venue_id for update;
  if not found then raise exception 'venue_not_found'; end if;
  if v_v.verification <> 'pending' then raise exception 'already_processed'; end if;
  if not p_approve and btrim(coalesce(p_note, '')) = '' then raise exception 'reason_required'; end if;
  update public.venues set verification = case when p_approve then 'verified' else 'rejected' end::public.verification_status,
    verification_note = p_note, verified_by = (select auth.uid()), verified_at = now()
  where id = v_v.id returning * into v_v;
  perform public.log_admin('verify_venue', 'venues', v_v.id::text, p_note);
  perform public.notify_user(v_v.partner_id,
    case when p_approve then 'venue_approved' else 'venue_rejected' end::public.notification_type,
    case when p_approve then 'Tempat disetujui' else 'Tempat ditolak' end,
    case when p_approve then v_v.name || ' sudah tayang.' else coalesce(p_note, '') end);
  return v_v;
end $$;

create function public.mark_notification_read(p_id uuid)
returns void
language sql security definer set search_path = ''
as $$
  update public.notifications set read_at = now()
  where id = p_id and recipient_id = (select auth.uid()) and read_at is null
$$;

create function public.mark_all_notifications_read()
returns void
language sql security definer set search_path = ''
as $$
  update public.notifications set read_at = now()
  where recipient_id = (select auth.uid()) and read_at is null
$$;
