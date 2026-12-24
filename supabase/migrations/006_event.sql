-- Event: pendaftaran, kuota, bayar, dan data contoh. Jalankan SATU KALI.
begin;
alter table public.events add column sport text not null default 'Umum';

-- jumlah slot terisi (tanpa membocorkan data peserta)
create function public.event_slots() returns table(event_id uuid, taken bigint)
language sql stable security definer set search_path = '' as $$
  select event_id, count(*) from public.event_registrations
  where status <> 'ditolak' group by event_id;
$$;

create function public.register_event(p_event_id uuid, p_name text, p_email text, p_phone text, p_notes text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_event public.events; v_id uuid;
begin
  if auth.uid() is null then raise exception 'Silakan login'; end if;
  -- baris event dikunci, sehingga kuota tidak bisa terlampaui
  select * into v_event from public.events where id = p_event_id for update;
  if v_event.id is null or not v_event.is_active or v_event.starts_at <= now() then
    raise exception 'Pendaftaran sudah ditutup';
  end if;
  if exists (select 1 from public.event_registrations where event_id = p_event_id and user_id = auth.uid()) then
    raise exception 'Anda sudah terdaftar di event ini';
  end if;
  if (select count(*) from public.event_registrations where event_id = p_event_id and status <> 'ditolak') >= v_event.capacity then
    raise exception 'Kuota sudah penuh';
  end if;
  if trim(p_name) = '' or trim(p_email) = '' or trim(p_phone) = '' then
    raise exception 'Data peserta belum lengkap';
  end if;
  insert into public.event_registrations (event_id, user_id, participant_name, email, phone, notes)
  values (p_event_id, auth.uid(), trim(p_name), trim(p_email), trim(p_phone), coalesce(p_notes,''))
  returning id into v_id;
  return v_id;
end $$;

create function public.submit_event_payment(p_registration_id uuid, p_method text, p_path text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_fee numeric;
begin
  select e.fee into v_fee from public.event_registrations r join public.events e on e.id = r.event_id
  where r.id = p_registration_id and r.user_id = auth.uid() and r.status = 'menunggu' for update of r;
  if v_fee is null or v_fee = 0 then raise exception 'Pendaftaran ini tidak menerima bukti bayar'; end if;
  if p_method not in ('bca','bri','bni','mandiri','qris','gopay','dana','ovo') then
    raise exception 'Metode tidak valid';
  end if;
  if split_part(p_path,'/',1) <> auth.uid()::text or not exists
     (select 1 from storage.objects where bucket_id = 'payment-proofs' and name = p_path) then
    raise exception 'File bukti tidak valid';
  end if;
  if exists (select 1 from public.payments where registration_id = p_registration_id and status <> 'ditolak') then
    raise exception 'Bukti sudah dikirim';
  end if;
  insert into public.payments (registration_id, method, amount, proof_path)
  values (p_registration_id, p_method, v_fee, p_path)
  on conflict (registration_id) do update set method = excluded.method, proof_path = excluded.proof_path,
    status = 'menunggu_verifikasi', rejection_reason = null, verified_by = null, verified_at = null;
end $$;

revoke execute on function public.event_slots(), public.register_event(uuid,text,text,text,text),
  public.submit_event_payment(uuid,text,text) from public, anon;
grant execute on function public.event_slots(), public.register_event(uuid,text,text,text,text),
  public.submit_event_payment(uuid,text,text) to authenticated;

insert into public.events (name, sport, description, location, starts_at, fee, capacity, poster_url) values
 ('SAPULAGA Futsal Tournament 2027','Futsal','Turnamen futsal amatir dan komunitas dengan sistem gugur.',
  'GOR Soemantri Brodjonegoro, Jakarta Selatan','2027-01-18 08:00+07',350000,32,'assets/images/events/futsal.jpg'),
 ('Fun Run 5K Jakarta','Running','Lari santai 5 kilometer untuk semua usia.',
  'Kawasan GBK Senayan, Jakarta','2027-02-02 06:00+07',150000,250,'assets/images/events/funrun.jpg'),
 ('Badminton Competition','Badminton','Kompetisi badminton tingkat komunitas.',
  'Istora Senayan, Jakarta','2027-02-15 09:00+07',250000,16,'assets/images/events/badminton.jpg');
commit;
select 'event siap' as hasil;
