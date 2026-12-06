# Data Bisa

Aplikasi Flutter Android untuk pencatatan pengajuan konsumen, pemantauan pencapaian, pencarian database, estimasi sisa tenor, dan laporan PDF.

## Fitur

- Dashboard pengajuan hari ini dan bulan ini, total limit, grafik aktivitas 7 hari, dan ringkasan VAS.
- Form input nama konsumen, nomor telepon, nomor kontrak, tanggal pengajuan, limit, promo, tenor, pilihan VAS (Aman+, Santai 12, Santai 24, TECPRO), dan HP yang diambil.
- Database lokal SQLite dengan pencarian berdasarkan nama, nomor kontrak, atau nomor telepon.
- Detail konsumen, edit, dan hapus data.
- Tenor diisi manual dalam bulan. Aplikasi menghitung estimasi sisa bulan berdasarkan tanggal pengajuan.
- Laporan harian, mingguan, dan bulanan dengan ringkasan total pengajuan, total limit, pilihan VAS, dan rincian konsumen.
- Ekspor dan berbagi PDF langsung dari Android.
- Tampilan colorful, animasi transisi, kartu metrik, dan grafik.

## Cara kerja estimasi sisa tenor

Sistem menghitung bulan penuh yang telah berlalu sejak tanggal pengajuan, lalu menguranginya dari tenor yang diinput. Contohnya tenor 12 bulan dengan tanggal pengajuan 10 Januari akan menampilkan 11 bulan tersisa pada 9 Februari dan 10 bulan tersisa pada 10 Maret. Ini **hanya estimasi** karena tanggal cicilan pertama bisa berbeda dari tanggal pengajuan. Cocokkan dengan jadwal kontrak resmi.

## Penyimpanan dan privasi

Database berada di penyimpanan aplikasi pada perangkat Android dan tidak dikirim ke server. Versi awal ini belum menggunakan enkripsi database, belum memiliki sinkronisasi cloud, dan belum menyediakan pemulihan otomatis. Data lokal dapat hilang ketika aplikasi dihapus atau data aplikasi dibersihkan. Gunakan kunci layar perangkat dan bagikan PDF hanya kepada pihak yang berwenang.

## Build APK otomatis dengan GitHub Actions

Workflow tersedia di `.github/workflows/build-apk.yml` dan membangun APK release menggunakan Flutter 3.50.2. Template Flutter 3.50 menetapkan minimum Android API 24 (Android 7.0 Nougat), sehingga aplikasi ini tidak mendukung Android yang lebih lama dari Android 7.0.

1. Buat repository baru di GitHub, misalnya `data-bisa`.
2. Ekstrak arsip proyek ini, lalu unggah seluruh isi folder proyek ke repository. Pastikan folder tersembunyi `.github/workflows` ikut terunggah.
3. Simpan perubahan ke branch `main`.
4. Buka tab **Actions** pada repository dan pilih workflow **Build Data Bisa APK**. Workflow otomatis berjalan setelah push; bisa juga dijalankan melalui **Run workflow**.
5. Setelah status workflow berhasil, buka detail proses build. Di bagian **Artifacts**, unduh **Data-Bisa-APK**.
6. Ekstrak file ZIP artifact, lalu instal `app-release.apk` di ponsel Android. Saat diminta, izinkan pemasangan aplikasi dari sumber tersebut.

Untuk membuat APK versi baru, unggah perubahan ke branch `main` dan workflow akan berjalan kembali. Untuk membuat GitHub Release, buat tag dengan awalan `v`, misalnya `v1.0.1`; APK akan dilampirkan otomatis ke release tersebut.

## Menjalankan secara lokal

Memerlukan Flutter 3.50.2 dan Android SDK. Folder Android dibuat otomatis oleh workflow GitHub; untuk build lokal, buat scaffolding Android terlebih dahulu.

```bash
flutter create --platforms=android --org com.databisa --project-name data_bisa .
flutter pub get
flutter test
flutter run
flutter build apk --release
```

APK hasil build ada di `build/app/outputs/flutter-apk/app-release.apk`.
