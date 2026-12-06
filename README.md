# SawitNiaga Admin — Aplikasi Flutter Android

Aplikasi Android berbasis **Flutter (Dart / Material 3)** yang terhubung langsung ke server **Python Flask** untuk:
1. **Pantau Orderan Masuk & Notifikasi Real-Time** — Notifikasi push lokal Android (`flutter_local_notifications`) + badge lonceng saat orderan baru masuk, filter status, detail item, serta tombol proses/kirim/selesai.
2. **Laporan Orderan** — Rekap omzet, total liter minyak goreng, jumlah transaksi, serta rincian metode pembayaran per periode.
3. **Menu Setoran** — Pantau kas yang belum disetor, catat setoran kurir/kasir, dan verifikasi setoran.
4. **Tambah Produk Minyak Goreng** — Tambah varian kemasan baru langsung dari Android agar otomatis muncul di form order HTML.

## Cara Menjalankan di Android Studio / Emulator

1. Pastikan server Python Flask (`python_flask_app/app.py`) sudah berjalan di port `5000`.
2. Masuk ke folder `flutter_android_app` dan unduh dependensi:
   ```bash
   cd flutter_android_app
   flutter pub get
   ```
3. Jalankan ke emulator Android:
   ```bash
   flutter run
   ```
   > Catatan: Emulator Android menggunakan `http://10.0.2.2:5000` untuk mengakses `localhost:5000` di komputer Anda. Jika menjalankan di HP Android fisik, tekan ikon server di pojok kanan atas aplikasi lalu masukkan IP lokal komputer (misal `http://192.168.1.10:5000`).
