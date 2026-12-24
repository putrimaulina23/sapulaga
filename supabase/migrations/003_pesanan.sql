-- Fungsi pesanan dan pembayaran. Jalankan SATU KALI.
begin;

-- Membuat pesanan: harga dan stok diambil dari database, semua atau tidak sama sekali
create function public.create_order(p_address_id uuid, p_request_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid(); v_cart uuid; v_order uuid; v_address text;
  v_subtotal numeric := 0; v_shipping numeric := 25000; r record;
begin
  if v_user is null then raise exception 'Silakan login'; end if;
  select id into v_cart from public.carts where user_id = v_user for update;
  select id into v_order from public.orders where user_id = v_user and request_id = p_request_id;
  if v_order is not null then return v_order; end if;   -- cegah pesanan ganda

  select recipient_name || ' (' || phone || ')' || chr(10) || full_address || ', ' || city || ' ' || postal_code
    into v_address from public.addresses where id = p_address_id and user_id = v_user;
  if v_address is null then raise exception 'Alamat tidak ditemukan'; end if;
  if not exists (select 1 from public.cart_items where cart_id = v_cart) then
    raise exception 'Keranjang kosong';
  end if;

  insert into public.orders (user_id, shipping_address, subtotal, shipping_cost, total, request_id)
  values (v_user, v_address, 0, v_shipping, 0, p_request_id) returning id into v_order;

  for r in
    select c.quantity, v.id as variant_id, v.stock, v.size, v.color, p.name, p.price, p.is_active
    from public.cart_items c
    join public.product_variants v on v.id = c.variant_id
    join public.products p on p.id = v.product_id
    where c.cart_id = v_cart order by v.id for update of v
  loop
    if not r.is_active or r.stock < r.quantity then
      raise exception 'Stok % tidak cukup', r.name;
    end if;
    update public.product_variants set stock = stock - r.quantity where id = r.variant_id;
    insert into public.order_items (order_id, variant_id, product_name, variant_label, price, quantity)
    values (v_order, r.variant_id, r.name, concat_ws(', ', nullif(r.size,''), nullif(r.color,'')), r.price, r.quantity);
    v_subtotal := v_subtotal + r.price * r.quantity;
  end loop;

  update public.orders set subtotal = v_subtotal, total = v_subtotal + v_shipping where id = v_order;
  delete from public.cart_items where cart_id = v_cart;
  return v_order;
end $$;

create function public.submit_payment(p_order_id uuid, p_path text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_total numeric; v_status text;
begin
  select total, status into v_total, v_status from public.orders
    where id = p_order_id and user_id = auth.uid() for update;
  if v_status is null then raise exception 'Pesanan tidak ditemukan'; end if;
  if v_status not in ('menunggu_pembayaran','pembayaran_ditolak') then
    raise exception 'Pesanan ini tidak menerima bukti bayar';
  end if;
  if split_part(p_path,'/',1) <> auth.uid()::text or not exists
     (select 1 from storage.objects where bucket_id = 'payment-proofs' and name = p_path) then
    raise exception 'File bukti tidak valid';
  end if;
  insert into public.payments (order_id, amount, proof_path) values (p_order_id, v_total, p_path)
  on conflict (order_id) do update set proof_path = excluded.proof_path,
    status = 'menunggu_verifikasi', rejection_reason = null, verified_by = null, verified_at = null;
  update public.orders set status = 'menunggu_verifikasi' where id = p_order_id;
end $$;

create function public.cancel_order(p_order_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.orders set status = 'dibatalkan'
  where id = p_order_id and user_id = auth.uid()
    and status in ('menunggu_pembayaran','pembayaran_ditolak');
  if not found then raise exception 'Pesanan tidak bisa dibatalkan'; end if;
end $$;

-- stok kembali saat dibatalkan; pesanan batal tidak bisa dihidupkan lagi
create function public.handle_order_status() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.status = 'dibatalkan' and new.status <> 'dibatalkan' then
    raise exception 'Pesanan sudah dibatalkan';
  end if;
  if new.status = 'dibatalkan' and old.status <> 'dibatalkan' then
    update public.product_variants v set stock = v.stock + i.quantity
    from public.order_items i where i.order_id = new.id and i.variant_id = v.id;
  end if;
  return new;
end $$;
create trigger order_status before update of status on public.orders
  for each row execute function public.handle_order_status();

revoke execute on function public.create_order(uuid,uuid), public.submit_payment(uuid,text),
  public.cancel_order(uuid) from public, anon;
grant execute on function public.create_order(uuid,uuid), public.submit_payment(uuid,text),
  public.cancel_order(uuid) to authenticated;

commit;
select 'fungsi pesanan siap' as hasil;
