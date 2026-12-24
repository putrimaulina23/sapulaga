-- Checkout sebagian isi keranjang + kategori Voli dan Renang. Jalankan SATU KALI.
begin;
insert into public.categories (name) values ('Voli'),('Renang') on conflict (name) do nothing;

drop function public.create_order(uuid, uuid);
create function public.create_order(p_address_id uuid, p_request_id uuid, p_item_ids uuid[] default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid(); v_cart uuid; v_order uuid; v_address text;
  v_subtotal numeric := 0; v_shipping numeric := 25000; r record;
begin
  if v_user is null then raise exception 'Silakan login'; end if;
  select id into v_cart from public.carts where user_id = v_user for update;
  select id into v_order from public.orders where user_id = v_user and request_id = p_request_id;
  if v_order is not null then return v_order; end if;

  select recipient_name || ' (' || phone || ')' || chr(10) || full_address || ', ' || city || ' ' || postal_code
    into v_address from public.addresses where id = p_address_id and user_id = v_user;
  if v_address is null then raise exception 'Alamat tidak ditemukan'; end if;
  if not exists (select 1 from public.cart_items where cart_id = v_cart
                 and (p_item_ids is null or id = any(p_item_ids))) then
    raise exception 'Belum ada produk yang dipilih';
  end if;

  insert into public.orders (user_id, shipping_address, subtotal, shipping_cost, total, request_id)
  values (v_user, v_address, 0, v_shipping, 0, p_request_id) returning id into v_order;

  for r in
    select c.quantity, v.id as variant_id, v.stock, v.size, v.color, p.name, p.price, p.is_active
    from public.cart_items c
    join public.product_variants v on v.id = c.variant_id
    join public.products p on p.id = v.product_id
    where c.cart_id = v_cart and (p_item_ids is null or c.id = any(p_item_ids))
    order by v.id for update of v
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
  delete from public.cart_items where cart_id = v_cart and (p_item_ids is null or id = any(p_item_ids));
  return v_order;
end $$;
revoke execute on function public.create_order(uuid,uuid,uuid[]) from public, anon;
grant execute on function public.create_order(uuid,uuid,uuid[]) to authenticated;
commit;
select 'checkout pilihan siap' as hasil;
