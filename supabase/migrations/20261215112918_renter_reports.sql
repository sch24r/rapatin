-- Laporan mitra terhadap penyewa dibuat setara laporan penyewa: penyewa diberi tahu,
-- boleh menanggapi sekali dalam 24 jam, admin memutuskan noted / warning / damages.
-- Peringatan penyewa dicatat (3 = "penyewa bermasalah"). Ganti rugi dibayar penyewa lewat
-- QRIS (bukti diverifikasi admin), diteruskan ke mitra tanpa fee; tenggat 3 hari, lewat =
-- 1 peringatan tambahan + penyewa tak bisa booking baru sampai lunas / dibebaskan admin.
create table public.renter_warnings (
  id uuid primary key default gen_random_uuid(),
  renter_id uuid not null references public.profiles (id),
  booking_id uuid not null references public.bookings (id) on delete cascade,
  dispute_id uuid references public.disputes (id) on delete cascade,
  reason text not null check (reason in ('report_warning', 'damages_ordered', 'damages_unpaid')),
  created_at timestamptz not null default now()
);
create index renter_warnings_renter_idx on public.renter_warnings (renter_id);
alter table public.renter_warnings enable row level security;
create policy renter_warnings_read on public.renter_warnings
  for select to authenticated using (renter_id = (select auth.uid()) or (select public.is_admin()));
grant select on public.renter_warnings to authenticated;

alter table public.disputes
  add column renter_response text,
  add column renter_evidence_paths text[] not null default '{}',
  add column renter_responded_at timestamptz,
  add column damages_requested integer check (damages_requested > 0),
  add column damages_amount integer check (damages_amount > 0),
  add column damages_paid integer not null default 0 check (damages_paid >= 0),
  add column damages_due_at timestamptz,
  add column damages_overdue_at timestamptz,
  add column damages_waived_at timestamptz,
  add column damages_waive_reason text,
  add column damages_forwarded_at timestamptz,
  add column damages_forward_reference text;

alter table public.payments add column dispute_id uuid references public.disputes (id);

drop policy disputes_read on public.disputes;
create policy disputes_read on public.disputes
  for select to authenticated using (
    reporter_id = (select auth.uid())
    or (select public.is_admin())
    or exists (select 1 from public.bookings b where b.id = booking_id and (
         (reporter_role = 'renter' and b.venue_id in (select public.my_venue_ids()))
         or (reporter_role = 'partner' and b.renter_id = (select auth.uid()))))
  );

-- Bukti tanggapan penyewa ikut dibaca pihak terkait dan tak boleh dihapus.
drop policy dispute_evidence_read on storage.objects;
create policy dispute_evidence_read on storage.objects
  for select to authenticated using (
    bucket_id = 'dispute-evidence' and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or (select public.is_admin())
      or exists (
        select 1 from public.disputes d
        join public.bookings b on b.id = d.booking_id
        where ('dispute-evidence/' || name) = any (d.evidence_paths || d.partner_evidence_paths || d.renter_evidence_paths)
          and (b.venue_id in (select public.my_venue_ids()) or b.renter_id = (select auth.uid()))
      )
    )
  );
drop policy dispute_evidence_delete_orphan on storage.objects;
create policy dispute_evidence_delete_orphan on storage.objects
  for delete to authenticated using (
    bucket_id = 'dispute-evidence'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and not exists (
      select 1 from public.disputes d
      where ('dispute-evidence/' || name) = any (d.evidence_paths || d.partner_evidence_paths || d.renter_evidence_paths)
    )
  );

-- Penyewa dengan ganti rugi menunggak tak bisa membuat booking baru.
create function public.guard_renter_blocked()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null and exists (
    select 1 from public.disputes d join public.bookings b on b.id = d.booking_id
    where b.renter_id = new.renter_id and d.damages_overdue_at is not null
      and d.damages_paid < d.damages_amount and d.damages_waived_at is null
  ) then
    raise exception 'renter_blocked';
  end if;
  return new;
end $$;
revoke execute on function public.guard_renter_blocked() from public, anon, authenticated;
create trigger bookings_guard_renter_blocked before insert on public.bookings
for each row execute function public.guard_renter_blocked();

drop function public.open_dispute(uuid, text, text[]);
create function public.open_dispute(
  p_booking_id uuid, p_description text, p_evidence text[], p_damages integer default null
) returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid()); v_role public.user_role := (select public.app_role());
  v_b public.bookings; v_set public.platform_settings; v_d public.disputes;
begin
  if v_role not in ('renter', 'partner') then raise exception 'forbidden'; end if;
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if v_role = 'renter' and v_b.renter_id <> v_uid then raise exception 'forbidden'; end if;
  if v_role = 'partner' and not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_b.paid_at is null or v_b.status = 'cancelled' then raise exception 'invalid_status'; end if;
  select * into v_set from public.platform_settings;
  if now() < v_b.starts_at or now() > v_b.ends_at + make_interval(hours => v_set.dispute_window_after_end_hours) then
    raise exception 'dispute_window';
  end if;
  if length(btrim(coalesce(p_description, ''))) < 10 then raise exception 'description_required'; end if;
  if coalesce(array_length(p_evidence, 1), 0) not between 1 and 5 then raise exception 'evidence_required'; end if;
  if p_damages is not null and (v_role <> 'partner' or p_damages <= 0 or p_damages > 5000000) then
    raise exception 'invalid_amount';
  end if;
  if exists (select 1 from public.disputes where booking_id = v_b.id and reporter_id = v_uid) then
    raise exception 'dispute_exists';
  end if;
  insert into public.disputes (booking_id, reporter_id, reporter_role, description, evidence_paths, respond_by, damages_requested)
    values (v_b.id, v_uid, v_role, btrim(p_description), p_evidence, now() + interval '24 hours', p_damages)
    returning * into v_d;
  if v_role = 'renter' then
    update public.payouts set held_by_dispute = true, status = 'held'
      where booking_id = v_b.id and status in ('held', 'ready');
    perform public.notify_user((select partner_id from public.venues where id = v_b.venue_id), 'dispute_opened',
      'Laporan masalah ' || v_b.code, 'Tanggapi dalam 24 jam. Dana ditahan sampai admin memutuskan.', v_b.id);
  else
    perform public.notify_user(v_b.renter_id, 'dispute_opened', 'Mitra melaporkan masalah ' || v_b.code,
      'Kamu bisa menanggapi satu kali dalam 24 jam. Admin memutuskan setelahnya.', v_b.id);
  end if;
  perform public.notify_admins('dispute_opened', 'Sengketa baru ' || v_b.code,
    case when v_role = 'renter' then 'Penyewa' else 'Mitra' end || ' melapor. Pihak lawan punya 24 jam untuk menanggapi.', v_b.id);
  return v_d;
end $$;

create or replace function public.respond_dispute(p_dispute_id uuid, p_response text, p_evidence text[])
returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings; v_uid uuid := (select auth.uid());
begin
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  select * into v_b from public.bookings where id = v_d.booking_id;
  if v_d.status <> 'open' then raise exception 'already_processed'; end if;
  if length(btrim(coalesce(p_response, ''))) < 5 then raise exception 'description_required'; end if;
  if v_d.reporter_role = 'renter' then
    if not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
    if v_d.partner_responded_at is not null then raise exception 'already_responded'; end if;
    if now() > v_d.respond_by then raise exception 'respond_overdue'; end if;
    update public.disputes set partner_response = btrim(p_response),
      partner_evidence_paths = coalesce(p_evidence, '{}'), partner_responded_at = now()
    where id = v_d.id returning * into v_d;
  else
    if v_b.renter_id <> v_uid then raise exception 'forbidden'; end if;
    if v_d.renter_responded_at is not null then raise exception 'already_responded'; end if;
    if now() > v_d.respond_by then raise exception 'respond_overdue'; end if;
    update public.disputes set renter_response = btrim(p_response),
      renter_evidence_paths = coalesce(p_evidence, '{}'), renter_responded_at = now()
    where id = v_d.id returning * into v_d;
  end if;
  perform public.notify_admins('dispute_responded', 'Tanggapan masuk ' || v_b.code,
    'Sengketa siap diputuskan.', v_b.id);
  return v_d;
end $$;

drop function public.resolve_dispute(uuid, public.dispute_outcome, integer, text);
create function public.resolve_dispute(
  p_dispute_id uuid, p_outcome public.dispute_outcome,
  p_partial_refund integer default null, p_note text default null, p_damages integer default null
) returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare
  v_d public.disputes; v_b public.bookings; v_p public.payouts; v_net integer;
  v_refund integer := 0; v_renter_report boolean; v_partner uuid; v_who uuid;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_d.status <> 'open' then raise exception 'already_processed'; end if;
  select * into v_b from public.bookings where id = v_d.booking_id;
  select partner_id into v_partner from public.venues where id = v_b.venue_id;
  v_renter_report := v_d.reporter_role = 'renter';
  if now() <= v_d.respond_by and (
       (v_renter_report and v_d.partner_responded_at is null)
       or (not v_renter_report and v_d.renter_responded_at is null)) then
    raise exception 'await_response';
  end if;
  if v_renter_report and p_outcome not in ('release', 'full_refund', 'partial_refund') then raise exception 'invalid_outcome'; end if;
  if not v_renter_report and p_outcome not in ('noted', 'warning', 'damages') then raise exception 'invalid_outcome'; end if;
  if p_outcome = 'damages' and (coalesce(p_damages, 0) <= 0 or p_damages > coalesce(v_d.damages_requested, 5000000)) then
    raise exception 'invalid_amount';
  end if;
  select * into v_p from public.payouts where booking_id = v_b.id for update;
  v_net := coalesce(v_p.net, v_b.room_fee + v_b.min_order_total - v_b.discount
             - least((select partner_fee from public.platform_settings),
                     greatest(v_b.room_fee + v_b.min_order_total - v_b.discount, 0)));
  if p_outcome = 'partial_refund' and (coalesce(p_partial_refund, 0) <= 0 or p_partial_refund > v_net) then
    raise exception 'invalid_amount';
  end if;

  if v_renter_report and v_p.id is not null then
    if p_outcome = 'full_refund' then
      update public.payouts set status = 'cancelled', held_by_dispute = false where id = v_p.id;
      v_refund := v_b.paid_amount;
    elsif p_outcome = 'partial_refund' then
      update public.payouts set net = v_net - p_partial_refund, held_by_dispute = false,
        ready_at = greatest(ready_at, now()) where id = v_p.id;
      v_refund := p_partial_refund;
    else
      update public.payouts set held_by_dispute = false, ready_at = greatest(ready_at, now()) where id = v_p.id;
    end if;
  end if;

  if v_refund > 0 then
    insert into public.cancellations (booking_id, cancelled_by, reason, refund_amount)
      values (v_b.id, 'admin', 'Keputusan sengketa', v_refund)
      on conflict (booking_id) do update set refund_amount = excluded.refund_amount;
    insert into public.partner_penalties (partner_id, booking_id, reason)
      values (v_partner, v_b.id, 'dispute_upheld');
    perform public.notify_user(v_partner, 'partner_penalty', 'Penalti tercatat',
      'Laporan penyewa dinyatakan benar oleh admin.', v_b.id);
    perform public.notify_user(v_b.renter_id, 'refund_account_needed', 'Isi rekening refund ' || v_b.code,
      'Refund Rp' || v_refund || ' disetujui. Isi rekening tujuan di detail booking agar admin bisa mentransfer.', v_b.id);
  end if;

  if p_outcome in ('warning', 'damages') then
    insert into public.renter_warnings (renter_id, booking_id, dispute_id, reason)
      values (v_b.renter_id, v_b.id, v_d.id, case when p_outcome = 'warning' then 'report_warning' else 'damages_ordered' end);
    perform public.notify_user(v_b.renter_id, 'renter_warning', 'Peringatan untuk akunmu',
      'Laporan mitra untuk ' || v_b.code || ' dinyatakan benar oleh admin.', v_b.id);
  end if;
  if p_outcome = 'damages' then
    update public.disputes set damages_amount = p_damages, damages_due_at = now() + interval '3 days' where id = v_d.id;
    perform public.notify_user(v_b.renter_id, 'damage_claim', 'Ganti rugi ' || v_b.code,
      'Bayar Rp' || p_damages || ' lewat QRIS di detail booking dalam 3 hari.', v_b.id);
  end if;

  update public.disputes set status = 'resolved', outcome = p_outcome, partial_refund_amount = p_partial_refund,
    admin_note = p_note, admin_id = (select auth.uid()), resolved_at = now()
  where id = v_d.id returning * into v_d;
  perform public.log_admin('resolve_dispute', 'disputes', v_d.id::text, p_outcome::text);
  for v_who in select distinct x from unnest(array[v_d.reporter_id, case when v_renter_report then v_partner else v_b.renter_id end]) x where x is not null loop
    perform public.notify_user(v_who, 'dispute_resolved', 'Laporan ' || v_b.code || ' diputuskan',
      'Keputusan admin: ' || p_outcome::text || '. Keputusan bersifat final.', v_b.id);
  end loop;
  return v_d;
end $$;

-- Penyewa mengunggah bukti bayar ganti rugi.
create function public.submit_damages_proof(
  p_dispute_id uuid, p_proof_path text, p_proof_hash text, p_sender_bank text, p_sender_account_name text
) returns public.payments
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings; v_p public.payments;
begin
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  select * into v_b from public.bookings where id = v_d.booking_id;
  if v_b.renter_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  if v_d.damages_amount is null or v_d.damages_paid >= v_d.damages_amount or v_d.damages_waived_at is not null then
    raise exception 'invalid_status';
  end if;
  if exists (select 1 from public.payments where dispute_id = v_d.id and status = 'pending') then
    raise exception 'already_processed';
  end if;
  if length(btrim(coalesce(p_sender_account_name, ''))) < 3 then raise exception 'sender_name_required'; end if;
  if btrim(coalesce(p_sender_bank, '')) = '' then raise exception 'sender_bank_required'; end if;
  if coalesce(p_proof_path, '') = '' or coalesce(p_proof_hash, '') = '' then raise exception 'proof_required'; end if;
  if exists (select 1 from public.payments where proof_hash = p_proof_hash and status <> 'rejected') then
    raise exception 'duplicate_proof';
  end if;
  insert into public.payments (booking_id, dispute_id, proof_path, proof_hash, sender_bank, sender_account_name)
    values (v_b.id, v_d.id, p_proof_path, p_proof_hash, p_sender_bank, btrim(p_sender_account_name))
    returning * into v_p;
  perform public.notify_admins('damage_claim', 'Bukti ganti rugi ' || v_b.code, 'Verifikasi pembayaran ganti rugi.', v_b.id);
  return v_p;
end $$;

create function public.verify_damages_payment(
  p_payment_id uuid, p_accept boolean, p_reject_reason text default null, p_amount integer default null
) returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare v_p public.payments; v_d public.disputes; v_b public.bookings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_p from public.payments where id = p_payment_id and dispute_id is not null for update;
  if not found then raise exception 'payment_not_found'; end if;
  if v_p.status <> 'pending' then raise exception 'already_processed'; end if;
  select * into v_d from public.disputes where id = v_p.dispute_id for update;
  select * into v_b from public.bookings where id = v_d.booking_id;
  if p_accept then
    if p_amount is null or p_amount <= 0 then raise exception 'amount_required'; end if;
    if p_amount > v_d.damages_amount - v_d.damages_paid then raise exception 'invalid_amount'; end if;
    update public.payments set status = 'valid', confirmed_amount = p_amount,
      admin_id = (select auth.uid()), verified_at = now() where id = v_p.id;
    update public.disputes set damages_paid = damages_paid + p_amount where id = v_d.id returning * into v_d;
    perform public.log_admin('accept_damages', 'payments', v_p.id::text, p_amount::text);
    perform public.notify_user(v_b.renter_id, 'damage_claim',
      case when v_d.damages_paid >= v_d.damages_amount then 'Ganti rugi lunas' else 'Ganti rugi baru sebagian' end,
      case when v_d.damages_paid >= v_d.damages_amount then 'Terima kasih. Dana diteruskan ke mitra.'
           else 'Sisa Rp' || (v_d.damages_amount - v_d.damages_paid) || '. Unggah bukti pelunasan.' end, v_b.id);
  else
    if btrim(coalesce(p_reject_reason, '')) = '' then raise exception 'reason_required'; end if;
    update public.payments set status = 'rejected', reject_reason = p_reject_reason,
      admin_id = (select auth.uid()), verified_at = now() where id = v_p.id;
    perform public.log_admin('reject_damages', 'payments', v_p.id::text, p_reject_reason);
    perform public.notify_user(v_b.renter_id, 'proof_rejected', 'Bukti ganti rugi ditolak', p_reject_reason, v_b.id);
  end if;
  return v_d;
end $$;

create function public.forward_damages(p_dispute_id uuid, p_reference text)
returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings; v_partner uuid;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_d.damages_amount is null or v_d.damages_paid < v_d.damages_amount then raise exception 'invalid_status'; end if;
  if v_d.damages_forwarded_at is not null then raise exception 'already_processed'; end if;
  if length(btrim(coalesce(p_reference, ''))) < 4 then raise exception 'reference_required'; end if;
  update public.disputes set damages_forwarded_at = now(), damages_forward_reference = btrim(p_reference)
    where id = v_d.id returning * into v_d;
  select * into v_b from public.bookings where id = v_d.booking_id;
  select partner_id into v_partner from public.venues where id = v_b.venue_id;
  perform public.log_admin('forward_damages', 'disputes', v_d.id::text, p_reference);
  perform public.notify_user(v_partner, 'damage_claim', 'Ganti rugi diteruskan',
    'Rp' || v_d.damages_amount || ' untuk ' || v_b.code || ' sudah ditransfer ke rekeningmu (tanpa fee).', v_b.id);
  return v_d;
end $$;

create function public.waive_damages(p_dispute_id uuid, p_reason text)
returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_d.damages_amount is null or v_d.damages_paid >= v_d.damages_amount or v_d.damages_waived_at is not null then
    raise exception 'invalid_status';
  end if;
  if btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;
  update public.disputes set damages_waived_at = now(), damages_waive_reason = btrim(p_reason)
    where id = v_d.id returning * into v_d;
  select * into v_b from public.bookings where id = v_d.booking_id;
  perform public.log_admin('waive_damages', 'disputes', v_d.id::text, p_reason);
  perform public.notify_user(v_b.renter_id, 'damage_claim', 'Ganti rugi dibebaskan',
    'Admin membebaskan ganti rugi ' || v_b.code || '. Akunmu bisa booking lagi.', v_b.id);
  return v_d;
end $$;
revoke execute on function public.submit_damages_proof(uuid, text, text, text, text),
  public.verify_damages_payment(uuid, boolean, text, integer), public.forward_damages(uuid, text),
  public.waive_damages(uuid, text), public.open_dispute(uuid, text, text[], integer),
  public.resolve_dispute(uuid, public.dispute_outcome, integer, text, integer) from public, anon;
grant execute on function public.submit_damages_proof(uuid, text, text, text, text),
  public.verify_damages_payment(uuid, boolean, text, integer), public.forward_damages(uuid, text),
  public.waive_damages(uuid, text), public.open_dispute(uuid, text, text[], integer),
  public.resolve_dispute(uuid, public.dispute_outcome, integer, text, integer) to authenticated;

create or replace function public.mark_overdue_disputes()
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings;
begin
  for v_d in select * from public.disputes
             where status = 'open' and not respond_overdue and now() > respond_by
               and ((reporter_role = 'renter' and partner_responded_at is null)
                 or (reporter_role = 'partner' and renter_responded_at is null)) for update skip locked loop
    update public.disputes set respond_overdue = true where id = v_d.id;
    select * into v_b from public.bookings where id = v_d.booking_id;
    perform public.notify_admins('dispute_overdue',
      case when v_d.reporter_role = 'renter' then 'Mitra' else 'Penyewa' end || ' tidak menanggapi ' || v_b.code,
      'Tenggat 24 jam lewat. Sengketa bisa diputuskan sekarang.', v_d.booking_id);
  end loop;
  -- Ganti rugi menunggak: 1 peringatan tambahan; guard_renter_blocked memblokir booking baru.
  for v_d in select * from public.disputes
             where damages_amount is not null and damages_paid < damages_amount and damages_waived_at is null
               and damages_overdue_at is null and now() > damages_due_at for update skip locked loop
    update public.disputes set damages_overdue_at = now() where id = v_d.id;
    select * into v_b from public.bookings where id = v_d.booking_id;
    insert into public.renter_warnings (renter_id, booking_id, dispute_id, reason)
      values (v_b.renter_id, v_b.id, v_d.id, 'damages_unpaid');
    perform public.notify_user(v_b.renter_id, 'renter_warning', 'Ganti rugi belum dibayar',
      'Tenggat 3 hari lewat. Kamu tak bisa booking baru sampai ganti rugi dibayar.', v_b.id);
    perform public.notify_admins('damage_claim', 'Ganti rugi menunggak ' || v_b.code,
      'Penyewa diblokir dari booking baru sampai membayar atau dibebaskan.', v_b.id);
  end loop;
end $$;
revoke execute on function public.mark_overdue_disputes() from public, anon, authenticated;

alter publication supabase_realtime add table public.renter_warnings;
