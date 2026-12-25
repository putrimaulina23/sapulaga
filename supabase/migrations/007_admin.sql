-- Verifikasi pembayaran, status pesanan, dan peserta. Jalankan SATU KALI.
begin;

create function public.verify_payment(p_payment_id uuid, p_approve boolean, p_reason text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare v public.payments; v_user uuid; v_order_status text;
begin
  if not public.is_admin() then raise exception 'Khusus admin'; end if;
  select * into v from public.payments where id = p_payment_id for update;
  if v.id is null or v.status <> 'menunggu_verifikasi' then
    raise exception 'Pembayaran sudah diproses';
  end if;
  if not p_approve and coalesce(trim(p_reason),'') = '' then
    raise exception 'Alasan penolakan wajib diisi';
  end if;
  if v.order_id is not null then
    select user_id, status into v_user, v_order_status from public.orders where id = v.order_id for update;
    if v_order_status <> 'menunggu_verifikasi' then raise exception 'Pesanan sudah berubah status'; end if;
    update public.orders set status = case when p_approve then 'diproses' else 'pembayaran_ditolak' end
    where id = v.order_id;
  else
    select user_id into v_user from public.event_registrations where id = v.registration_id;
    if p_approve then
      update public.event_registrations set status = 'dikonfirmasi' where id = v.registration_id and status = 'menunggu';
      if not found then raise exception 'Pendaftaran sudah diproses'; end if;
    end if;
  end if;
  update public.payments set status = case when p_approve then 'diterima' else 'ditolak' end,
    rejection_reason = case when p_approve then null else trim(p_reason) end,
    verified_by = auth.uid(), verified_at = now() where id = v.id;
  insert into public.notifications (user_id, title, message) values (v_user,
    case when p_approve then 'Pembayaran diterima' else 'Pembayaran ditolak' end,
    case when p_approve then 'Pembayaran Anda sudah diverifikasi.' else 'Alasan: ' || trim(p_reason) end);
end $$;

create function public.set_order_status(p_order_id uuid, p_status text)
returns void language plpgsql security definer set search_path = '' as $$
declare v public.orders;
begin
  if not public.is_admin() then raise exception 'Khusus admin'; end if;
  select * into v from public.orders where id = p_order_id for update;
  if v.id is null or not (
       (v.status = 'diproses' and p_status = 'dikirim')
    or (v.status = 'dikirim' and p_status = 'selesai')
    or (v.status in ('menunggu_pembayaran','menunggu_verifikasi','pembayaran_ditolak','diproses') and p_status = 'dibatalkan')
  ) then raise exception 'Perubahan status tidak diizinkan'; end if;
  update public.orders set status = p_status where id = p_order_id;
  insert into public.notifications (user_id, title, message)
  values (v.user_id, 'Status pesanan', v.order_number || ': ' || p_status);
end $$;

create function public.set_registration_status(p_id uuid, p_status text)
returns void language plpgsql security definer set search_path = '' as $$
declare v public.event_registrations; v_fee numeric;
begin
  if not public.is_admin() then raise exception 'Khusus admin'; end if;
  select * into v from public.event_registrations where id = p_id for update;
  if v.id is null or v.status <> 'menunggu' or p_status not in ('dikonfirmasi','ditolak') then
    raise exception 'Perubahan status tidak diizinkan';
  end if;
  select fee into v_fee from public.events where id = v.event_id;
  if p_status = 'dikonfirmasi' and v_fee > 0 and not exists
     (select 1 from public.payments where registration_id = p_id and status = 'diterima') then
    raise exception 'Verifikasi pembayarannya dulu';
  end if;
  update public.event_registrations set status = p_status where id = p_id;
  insert into public.notifications (user_id, title, message)
  values (v.user_id, 'Pendaftaran event', 'Status pendaftaran: ' || p_status);
end $$;

-- status hanya boleh berubah lewat fungsi di atas, supaya selalu konsisten
revoke update on public.orders, public.event_registrations, public.payments from authenticated;
revoke update (status) on public.orders, public.event_registrations from authenticated;
revoke update (status, rejection_reason, verified_by, verified_at) on public.payments from authenticated;

revoke execute on function public.verify_payment(uuid,boolean,text), public.set_order_status(uuid,text),
  public.set_registration_status(uuid,text) from public, anon;
grant execute on function public.verify_payment(uuid,boolean,text), public.set_order_status(uuid,text),
  public.set_registration_status(uuid,text) to authenticated;
commit;
select 'fungsi admin siap' as hasil;
