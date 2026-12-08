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
   > Catatan: Emulator Android menggunakan `http://10.0.2.2:5000` untuk mengakses `localhost:5000` di komputer Anda. Jika menjalankan di HP Android fisik atau server PythonAnywhere, tekan ikon server di pojok kanan atas aplikasi lalu masukkan URL server Anda (misal `https://<username>.pythonanywhere.com`).

## Build Debug APK Otomatis di GitHub (GitHub Actions)

Repositori ini sudah dilengkapi workflow **GitHub Actions** (`.github/workflows/build-flutter-android.yml`) dan skrip persiapan Android (`tool/prepare_android.py`) untuk menghasilkan file installer **`app-debug.apk`** secara otomatis di GitHub tanpa perlu konfigurasi signing release atau menginstal Android Studio secara lokal:

1. **Push ke GitHub**
   - Anda bisa mengunggah seluruh proyek ini ke GitHub, atau mengunduh **Download Flutter (.zip)** dari menu **Kode Sumber**, mengekstraknya, lalu push ke repositori GitHub Anda.
2. **Atur URL Server Flask / PythonAnywhere (Opsional)**
   - Buka **Settings → Secrets and variables → Actions → Variables** di repositori GitHub Anda, lalu tambahkan variable `FLASK_API_URL` (contoh: `https://<username>.pythonanywhere.com`).
   - Atau jalankan manual lewat tab **Actions → Build Flutter Android Debug APK → Run workflow** dan isi kolom `api_base_url`.
3. **Unduh File `.apk` Debug**
   - Setelah workflow selesai (status hijau), buka halaman workflow tersebut dan unduh artifact **`sawitniaga-admin-debug-apk`** berisi file `app-debug.apk` siap pasang di HP Android.
   - Jika Anda melakukan `git tag v1.0.0 && git push origin v1.0.0`, file `app-debug.apk` juga otomatis diterbitkan ke halaman **GitHub Releases**.
