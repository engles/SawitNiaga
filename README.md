# SawitNiaga Admin — Aplikasi Web React

Aplikasi administrasi berbasis **React + TypeScript + Tailwind CSS (Vite)** untuk memantau dan mengelola operasional penjualan minyak goreng SawitNiaga:

1. **Orderan Masuk & Notifikasi** — Polling notifikasi real-time dengan badge lonceng, filter status (`Semua`, `Baru`, `Diproses`, `Dikirim`, `Selesai`), rincian item order, serta aksi proses, kirim, selesai, batalkan, atau hapus semua order.
2. **Laporan Orderan** — Rekap omzet harga jual, total volume (liter), jumlah transaksi, tagihan belum disetor (basis harga beli), laba bersih, rincian metode pembayaran, serta rekapitulasi setoran kas per periode (`Hari Ini`, `7 Hari`, `Bulan Ini`, `Semua`).
3. **Menu Setoran** — Pantau tagihan kas yang belum disetor berdasarkan harga beli, catat setoran baru, verifikasi setoran, serta hapus atau bersihkan riwayat setoran.
4. **Produk Minyak** — Tambah, edit, dan hapus varian produk minyak goreng beserta harga beli, harga jual, isi liter, stok, kategori (`Eceran`, `UMKM`, `Grosir`), dan kode SKU.

## Menjalankan Secara Lokal

```bash
npm install
npm run dev
```

Secara default aplikasi menggunakan penyimpanan lokal browser (`localStorage`) agar langsung berjalan tanpa backend terpisah. Jika ingin menghubungkan ke server Flask eksternal, klik ikon server di pojok kanan atas aplikasi (`Alamat Server Flask`) lalu masukkan Base URL API Anda (atau atur `VITE_API_BASE_URL` di `.env`).

## Build Produksi

```bash
npm run build
```
