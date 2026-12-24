-- Pilihan metode pembayaran. Jalankan SATU KALI, setelah 003.
begin;
alter table public.orders add column payment_method text not null default 'bca'
  check (payment_method in ('bca','bri','bni','mandiri','qris','gopay','dana','ovo','cod'));

create function public.choose_payment(p_order_id uuid, p_method text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.orders set payment_method = p_method,
    status = case when p_method = 'cod' then 'diproses' else status end
  where id = p_order_id and user_id = auth.uid()
    and status in ('menunggu_pembayaran','pembayaran_ditolak');
  if not found then raise exception 'Metode pembayaran tidak bisa diubah'; end if;
end $$;
revoke execute on function public.choose_payment(uuid,text) from public, anon;
grant execute on function public.choose_payment(uuid,text) to authenticated;

create function public.copy_payment_method() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.order_id is not null then
    select payment_method into new.method from public.orders where id = new.order_id;
  end if;
  return new;
end $$;
create trigger payment_method before insert or update of proof_path on public.payments
  for each row execute function public.copy_payment_method();
commit;
select 'metode pembayaran siap' as hasil;
