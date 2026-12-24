-- Data produk contoh. Jalankan SATU KALI.
with data(category, name, description, price, image, variants) as (values
 ('Sepak Bola','Sepatu Futsal Velocity Pro','Sepatu futsal lincah untuk lapangan indoor.',549000,'futsal',
   '[["39","Navy Pink",5],["40","Navy Pink",8],["41","Navy Pink",6]]'),
 ('Badminton','Raket Badminton Carbon X9','Raket karbon ringan untuk smash cepat.',680000,'raket','[["4U","",15]]'),
 ('Basket','Bola Basket Grip Pro 7','Bola ukuran 7 dengan cengkeraman kuat.',325000,'basket','[["7","",38]]'),
 ('Running','Sepatu Lari AeroStride','Sepatu lari empuk untuk latihan harian.',799000,'lari',
   '[["40","Putih Coral",4],["42","Putih Coral",3]]'),
 ('Sepak Bola','Jersey DryFit SAPULAGA','Jersey cepat kering dan nyaman.',189000,'jersey',
   '[["M","Navy Pink",10],["L","Navy Pink",12],["XL","Navy Pink",7]]'),
 ('Fitness','Dumbbell Hexa 10kg (Sepasang)','Dumbbell hexagonal anti gelinding.',450000,'dumbbell','[["10kg","",9]]')
), added as (
  insert into public.products (category_id, name, description, price, image_url)
  select c.id, d.name, d.description, d.price, 'assets/images/products/' || d.image || '.jpg'
  from data d join public.categories c on c.name = d.category
  where not exists (select 1 from public.products p where p.name = d.name)
  returning id, name
)
insert into public.product_variants (product_id, size, color, stock)
select a.id, v->>0, v->>1, (v->>2)::int
from added a join data d on d.name = a.name
cross join lateral jsonb_array_elements(d.variants::jsonb) v;

select p.name, sum(v.stock) as stok from public.products p
join public.product_variants v on v.product_id = p.id group by p.name order by p.name;
