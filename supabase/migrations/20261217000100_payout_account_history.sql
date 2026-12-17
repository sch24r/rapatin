-- Riwayat rekening pencairan mitra + akses baca mitra ke koreksi admin miliknya.
--
-- 1. payout_account_changes: tiap mitra mengganti rekening (set_payout_account)
--    tercatat rekening lama, baru, dan waktunya.
-- 2. recipient_corrections: pemilik item boleh membaca koreksi miliknya sendiri
--    (sebelumnya hanya admin), supaya linimasa rekening di aplikasi lengkap.

create table public.payout_account_changes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  old_bank text, old_account_number text, old_account_name text,
  new_bank text not null, new_account_number text not null, new_account_name text not null,
  changed_at timestamptz not null default now()
);
create index payout_account_changes_user_idx on public.payout_account_changes (user_id, changed_at desc);
alter table public.payout_account_changes enable row level security;
create policy payout_account_changes_owner_read on public.payout_account_changes
  for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
grant select on public.payout_account_changes to authenticated;

create policy recipient_corrections_owner_read on public.recipient_corrections
  for select to authenticated using (owner_id = (select auth.uid()));

-- set_payout_account: sama seperti sebelumnya, ditambah pencatatan riwayat.
create or replace function public.set_payout_account(
  p_bank text, p_account_number text, p_account_name text
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_ob text; v_on text; v_oa text;
begin
  if not exists (select 1 from public.profiles where id = v_uid and role = 'partner') then
    raise exception 'forbidden';
  end if;
  if btrim(coalesce(p_bank, '')) = '' or length(coalesce(p_account_number, '')) < 8
     or length(btrim(coalesce(p_account_name, ''))) < 3 then
    raise exception 'payout_account_invalid';
  end if;
  select bank_name, bank_account_number, bank_account_name into v_ob, v_on, v_oa
    from public.profiles where id = v_uid;
  perform set_config('app.payout_account', 'on', true);
  update public.profiles set
    bank_name = btrim(p_bank), bank_account_number = p_account_number,
    bank_account_name = btrim(p_account_name)
  where id = v_uid;
  perform set_config('app.payout_account', 'off', true);
  if (v_ob, v_on, v_oa) is distinct from (btrim(p_bank), p_account_number, btrim(p_account_name)) then
    insert into public.payout_account_changes (
      user_id, old_bank, old_account_number, old_account_name,
      new_bank, new_account_number, new_account_name
    ) values (
      v_uid, v_ob, v_on, v_oa, btrim(p_bank), p_account_number, btrim(p_account_name)
    );
  end if;
  -- Payout yang sudah ada tetap memakai rekening saat booking lunas; rekening
  -- baru berlaku untuk booking berikutnya. Koreksi hanya lewat admin_correct_recipient.
  perform public.notify_user(v_uid, 'recipient_corrected', 'Rekening pencairan diganti',
    'Rekening baru ' || btrim(p_bank) || ' ****' || right(p_account_number, 4)
    || ' berlaku untuk booking berikutnya. Pencairan yang sudah berjalan tetap ke rekening lama.');
end $$;
