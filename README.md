# SAPULAGA

**Satu Pusat Layanan Gaya Olahraga**: aplikasi Android untuk belanja perlengkapan olahraga dan pendaftaran event olahraga.

## Fitur

**Pengguna**
- Daftar, login, logout, dan lupa kata sandi
- Katalog, pencarian, kategori, detail dan varian produk
- Keranjang, checkout, dan alamat pengiriman
- Unggah bukti pembayaran, riwayat pesanan, dan invoice
- Daftar event, riwayat pendaftaran, dan pembayaran event
- Edit profil, foto profil, dan notifikasi

**Admin**
- Dashboard ringkasan
- CRUD produk, kategori, dan event
- Verifikasi pembayaran dan kelola status pesanan
- Kelola peserta event
- Laporan penjualan harian dan bulanan

## Teknologi
Flutter, Dart, Riverpod, GoRouter, dan Supabase (Authentication, PostgreSQL, Storage, Row Level Security).

## Cara Instalasi

1. Pasang Flutter, lalu unduh repository ini.
2. Buat proyek di Supabase.
3. Di **SQL Editor**, jalankan file di `supabase/migrations` **berurutan**, dari `001` sampai `008`, masing-masing satu kali.
4. Di **Authentication**:
   - matikan **Confirm email** (hanya untuk pengujian);
   - tambahkan Redirect URL `com.sapulaga.sapulaga://reset`.
5. Salin `.env.example` menjadi `.env`, lalu isi:
   ```
   SUPABASE_URL=https://xxxx.supabase.co
   SUPABASE_PUBLISHABLE_KEY=isi_publishable_key
   ```
   Jangan gunakan `service_role` atau secret key.
6. Jalankan:
   ```
   flutter pub get
   flutter run
   ```

## Membuat Akun Admin
Daftar lewat aplikasi, lalu jalankan di SQL Editor:
```sql
update public.profiles set role = 'admin'
where id = (select id from auth.users where email = 'email_admin_anda');
```

## Membuat APK
```
flutter build apk --release
```
Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Struktur Folder
```
lib/
  core/      tema, router, widget, dan utilitas bersama
  features/  auth, dashboard, products, cart, checkout, payments,
             transactions, events, profile, notifications, admin
supabase/migrations/   skema database, keamanan, dan fungsi
assets/images/         logo dan gambar
```

## Keterbatasan
- Pembayaran transfer, QRIS, dan e-wallet **diverifikasi manual** oleh admin. Belum ada payment gateway.
- Kartu debit/kredit belum tersedia.
- Nomor rekening di aplikasi adalah **contoh**.
- Invoice hanya ditampilkan di layar.
- Gambar produk dan event hanya ilustrasi. Merek yang terlihat milik pemiliknya masing-masing.
