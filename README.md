# SAPULAGA

**Satu Pusat Layanan Gaya Olahraga**: aplikasi Android untuk belanja perlengkapan olahraga dan pendaftaran event olahraga.

## Fitur

### Pengguna
- Daftar, login, logout, dan lupa kata sandi
- Katalog, pencarian, kategori, detail dan varian produk
- Keranjang, checkout, dan alamat pengiriman
- Unggah bukti pembayaran, riwayat pesanan, dan invoice
- Daftar event, riwayat pendaftaran, dan pembayaran event
- Edit profil, foto profil, dan notifikasi

### Admin
- Dashboard ringkasan
- CRUD produk, kategori, dan event
- Verifikasi pembayaran dan kelola status pesanan
- Kelola peserta event
- Laporan penjualan harian dan bulanan


## Struktur Folder
- `lib/core`: tema, router, widget, dan utilitas
- `lib/features`: fitur aplikasi (auth, produk, keranjang, event, admin, dan lainnya)
- `supabase/migrations`: skema database, keamanan, dan fungsi
- `assets/images`: logo dan gambar

## Keterbatasan
- Pembayaran transfer, QRIS, dan e-wallet diverifikasi manual oleh admin.
- Kartu debit/kredit belum tersedia.
- Nomor rekening di aplikasi adalah contoh.
- Invoice hanya ditampilkan di layar.
- Gambar produk dan event hanya ilustrasi.
