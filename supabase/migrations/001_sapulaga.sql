-- SAPULAGA: tabel, keamanan (RLS), dan Storage. Jalankan SATU KALI di SQL Editor.
begin;

-- 1. TABEL
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  avatar_url text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  description text not null default '',
  price numeric(12,2) not null check (price >= 0),
  image_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
-- ukuran, warna, dan STOK (setiap produk punya minimal satu varian)
create table public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  size text not null default '',
  color text not null default '',
  stock integer not null default 0 check (stock >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (product_id, size, color)
);
create table public.carts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.cart_items (
  id uuid primary key default gen_random_uuid(),
  cart_id uuid not null references public.carts(id) on delete cascade,
  variant_id uuid not null references public.product_variants(id) on delete cascade,
  quantity integer not null check (quantity > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (cart_id, variant_id)
);
create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  recipient_name text not null,
  phone text not null,
  full_address text not null,
  city text not null,
  postal_code text not null,
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create sequence public.order_number_seq;
create table public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique
    default 'SPG-' || to_char(now(),'YYYYMMDD') || '-' || nextval('public.order_number_seq'),
  user_id uuid not null references public.profiles(id),
  shipping_address text not null,
  subtotal numeric(12,2) not null check (subtotal >= 0),
  shipping_cost numeric(12,2) not null default 0 check (shipping_cost >= 0),
  total numeric(12,2) not null check (total >= 0),
  status text not null default 'menunggu_pembayaran' check (status in
    ('menunggu_pembayaran','menunggu_verifikasi','diproses','dikirim','selesai','dibatalkan','pembayaran_ditolak')),
  request_id uuid not null,               -- mencegah pesanan ganda
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, request_id)
);
create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  variant_id uuid references public.product_variants(id) on delete set null,
  product_name text not null,
  variant_label text not null default '',
  price numeric(12,2) not null check (price >= 0),
  quantity integer not null check (quantity > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.events (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text not null default '',
  poster_url text,
  location text not null,
  starts_at timestamptz not null,
  fee numeric(12,2) not null default 0 check (fee >= 0),
  capacity integer not null check (capacity > 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.event_registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete cascade,
  participant_name text not null,
  email text not null,
  phone text not null,
  notes text not null default '',
  status text not null default 'menunggu' check (status in ('menunggu','dikonfirmasi','ditolak')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, user_id)              -- tidak bisa daftar dua kali
);
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid unique references public.orders(id) on delete cascade,
  registration_id uuid unique references public.event_registrations(id) on delete cascade,
  method text not null default 'transfer_bank',
  amount numeric(12,2) not null check (amount >= 0),
  proof_path text,
  status text not null default 'menunggu_verifikasi' check (status in ('menunggu_verifikasi','diterima','ditolak')),
  rejection_reason text,
  verified_by uuid references public.profiles(id) on delete set null,
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (num_nonnulls(order_id, registration_id) = 1)
);
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  message text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index on public.products(category_id);
create index on public.addresses(user_id);
create index on public.orders(user_id, created_at desc);
create index on public.order_items(order_id);
create index on public.event_registrations(user_id);
create index on public.notifications(user_id, created_at desc);

-- 2. FUNGSI DAN TRIGGER
create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create function public.set_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end $$;

-- profil dibuat otomatis saat register; role selalu 'user'
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), new.raw_user_meta_data->>'phone');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();
insert into public.profiles (id) select id from auth.users;

-- 3. HAK AKSES DAN RLS
do $$
declare t text;
begin
  foreach t in array array['profiles','categories','products','product_variants','carts','cart_items',
    'addresses','orders','order_items','events','event_registrations','payments','notifications']
  loop
    execute format('create trigger set_updated_at before update on public.%I for each row execute function public.set_updated_at()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('grant select on public.%I to authenticated', t);
  end loop;
end $$;

grant select on public.categories, public.products, public.product_variants, public.events to anon;
grant insert, update, delete on public.categories, public.products, public.product_variants,
  public.events, public.carts, public.cart_items, public.addresses to authenticated;
-- kolom role sengaja TIDAK bisa diubah dari aplikasi
grant update (full_name, phone, avatar_url) on public.profiles to authenticated;
grant update (status) on public.orders, public.event_registrations to authenticated;
grant update (status, rejection_reason, verified_by, verified_at) on public.payments to authenticated;
grant insert on public.notifications to authenticated;
grant update (is_read) on public.notifications to authenticated;

create policy "baca profil" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy "ubah profil sendiri" on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

create policy "baca kategori" on public.categories for select using (true);
create policy "admin kategori" on public.categories for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "baca produk" on public.products for select using (is_active or public.is_admin());
create policy "admin produk" on public.products for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "baca varian" on public.product_variants for select using (true);
create policy "admin varian" on public.product_variants for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "baca event" on public.events for select using (is_active or public.is_admin());
create policy "admin event" on public.events for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- is_admin() juga dipakai pembaca tanpa login
grant execute on function public.is_admin() to anon, authenticated;

create policy "keranjang sendiri" on public.carts for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "isi keranjang sendiri" on public.cart_items for all to authenticated
  using (exists (select 1 from public.carts c where c.id = cart_id and c.user_id = auth.uid()))
  with check (exists (select 1 from public.carts c where c.id = cart_id and c.user_id = auth.uid()));

create policy "alamat sendiri" on public.addresses for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "admin baca alamat" on public.addresses for select to authenticated using (public.is_admin());

create policy "baca pesanan" on public.orders for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy "admin ubah pesanan" on public.orders for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy "baca item pesanan" on public.order_items for select to authenticated
  using (public.is_admin() or exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid()));

create policy "baca pendaftaran" on public.event_registrations for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy "admin ubah pendaftaran" on public.event_registrations for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "baca pembayaran" on public.payments for select to authenticated using (
  public.is_admin()
  or exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
  or exists (select 1 from public.event_registrations r where r.id = registration_id and r.user_id = auth.uid()));
create policy "admin verifikasi" on public.payments for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "baca notifikasi" on public.notifications for select to authenticated using (user_id = auth.uid());
create policy "tandai dibaca" on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "admin kirim notifikasi" on public.notifications for insert to authenticated
  with check (public.is_admin());

-- 4. STORAGE (gambar katalog publik; bukti bayar dan foto profil privat)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
select b, b, b in ('product-images','event-posters'), 5242880, array['image/jpeg','image/png','image/webp']
from unnest(array['product-images','event-posters','payment-proofs','profile-images']) as b;

create policy "admin kelola gambar katalog" on storage.objects for all to authenticated
  using (bucket_id in ('product-images','event-posters') and public.is_admin())
  with check (bucket_id in ('product-images','event-posters') and public.is_admin());
-- file privat disimpan di folder bernama ID pengguna
create policy "unggah bukti sendiri" on storage.objects for insert to authenticated
  with check (bucket_id = 'payment-proofs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "baca bukti" on storage.objects for select to authenticated
  using (bucket_id = 'payment-proofs' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));
create policy "foto profil sendiri" on storage.objects for all to authenticated
  using (bucket_id = 'profile-images' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'profile-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "admin lihat foto profil" on storage.objects for select to authenticated
  using (bucket_id = 'profile-images' and public.is_admin());

-- 5. DATA AWAL
insert into public.categories (name) values ('Sepak Bola'),('Basket'),('Badminton'),('Running'),('Fitness');

commit;

select tablename, rowsecurity from pg_tables where schemaname = 'public' order by tablename;
