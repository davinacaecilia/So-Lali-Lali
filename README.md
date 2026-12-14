# SO LALI-LALI

**SO LALI-LALI** (*Supply Organizer, Laporan & Inventory*) adalah aplikasi mobile (Flutter) untuk manajemen dan pengelolaan persediaan bahan baku pada bisnis Food & Beverage, seperti restoran, kafe, kantin, bakery, cloud kitchen, dan usaha minuman.

Aplikasi ini memungkinkan pengguna untuk memantau stok bahan baku secara real-time, mengajukan permintaan restock, membuat dan menerima purchase order dari supplier, mengelola resep setiap menu, mencatat waste dan bahan kedaluwarsa, melakukan stock opname mingguan, serta mengurangi stok bahan secara otomatis berdasarkan menu yang terjual di kasir.

## Fitur

| No | Fitur | Keterangan |
|----|-------|-----------|
| 1 | **Manajemen Bahan Baku** | Mengelola data bahan baku, meliputi nama, kategori, satuan ukuran, foto, stok minimum (par level), batas kedaluwarsa, dan stok awal (opsional). |
| 2 | **Manajemen Menu & Resep (Bill of Materials)** | Mengatur nama, kategori, harga jual, foto, dan resep (bahan beserta takarannya) untuk setiap menu. |
| 3 | **Manajemen Supplier** | Menyimpan data supplier beserta bahan yang disuplai dan harganya. Supplier dapat ditandai sebagai supplier utama suatu bahan. |
| 4 | **Request Restock** | Kitchen mengajukan permintaan restock, lalu Owner menyetujui atau menolaknya. |
| 5 | **Purchase Order & Penerimaan Barang** | Purchasing membuat PO per bahan (dari request yang disetujui atau langsung), Owner menyetujui, lalu Purchasing mencatat penerimaan lengkap dengan foto nota dan tanggal kedaluwarsa. Penerimaan bisa dilakukan bertahap jika jumlah belum sesuai. |
| 6 | **Stock Management** | Memantau stok bahan secara real-time per batch. Stok bertambah saat barang diterima dan berkurang otomatis saat transaksi kasir, waste, atau hasil opname disetujui. |
| 7 | **Transaksi Kasir & Automatic Stock Deduction** | Kasir membuat transaksi dari menu yang tersedia. Stok bahan berkurang otomatis berdasarkan resep, mengikuti prinsip **FEFO** (batch yang paling dekat kedaluwarsa dipakai lebih dulu). |
| 8 | **Waste, Spoilage & Expiry** | Mencatat waste (rusak, tumpah) beserta alasan dan foto bukti. Batch yang sudah kedaluwarsa otomatis dicatat sebagai waste oleh sistem dan stoknya dikurangi. |
| 9 | **Stock Opname & Variance** | Sesi opname dibuat otomatis setiap minggu (Senin sampai Minggu). Kitchen atau Purchasing mencatat stok fisik semua bahan (dibantu scan QR/barcode), lalu dikirim ke Owner. Jika disetujui, stok mengikuti hasil opname. Jika ditolak, sesi dikembalikan ke draft beserta catatan Owner. Selisih (variance) ditampilkan per bahan. |
| 10 | **Notifikasi & Alert** | Notifikasi lokal di perangkat untuk kondisi stok menipis, bahan hampir kedaluwarsa, request/PO/opname yang menunggu keputusan, serta hasil keputusan Owner. Pengecekan berjalan berkala di latar belakang (sekitar tiap 15 menit), dilengkapi ikon lonceng notifikasi di dalam aplikasi. |
| 11 | **Review Aktivitas Owner** | Owner meninjau dan menyetujui atau menolak request restock, purchase order, dan opname, serta melihat riwayat penerimaan dan waste. |
| 12 | **Manajemen Staff** | Owner menambah akun staff, serta mengaktifkan atau menonaktifkan akunnya. |

## User Level

| Role | Hak akses |
|------|-----------|
| **Owner** | Kewenangan tertinggi. Mengelola bahan, menu, supplier, dan staff (tambah, edit, aktifkan/nonaktifkan), serta mereview aktivitas (request restock, purchase order, opname) dan riwayat penerimaan dan waste. |
| **Purchasing** | Melihat daftar bahan, membuat purchase order (dari request restock atau langsung), mencatat penerimaan barang, dan melakukan stock opname. |
| **Kitchen** | Melihat daftar menu, bahan, dan resep, mencatat waste, mengajukan request restock, dan melakukan opname mingguan. |
| **Kasir** | Membuat transaksi baru, melihat menu (tersedia dan tidak tersedia), serta melihat riwayat transaksi. |

## Alur Bisnis

**Autentikasi akun**
- Hanya **Owner** yang dapat mendaftar, mewakili perusahaan. Pendaftaran bisa lewat form atau akun Google.
- Pendaftaran lewat form memerlukan **kode OTP** yang dikirim ke email sebelum masuk ke dashboard.
- Fitur lupa password mengirim link ubah password ke email terdaftar. Akun Google tidak dapat mengubah password.
- Akun staff hanya dapat dibuat oleh Owner, dan hanya akun yang aktif yang dapat login.
- Data tiap perusahaan terpisah (*multi-tenant*): staff dan data Owner A tidak terlihat oleh Owner B.

**Request, Purchase Order, dan Penerimaan**
1. Kitchen membuat **request restock**.
2. Owner menyetujui atau menolak. Jika ditolak, alur berhenti.
3. Request yang disetujui masuk ke halaman Purchasing untuk dibuatkan **PO** per bahan. Pilihan supplier hanya yang menyediakan bahan tersebut, dan otomatis terisi supplier utama (atau supplier terakhir yang dipakai).
4. Owner menyetujui atau menolak PO. Jika ditolak, request kembali menjadi belum di-PO.
5. Jika disetujui, PO masuk ke halaman **Terima**. Purchasing mengisi jumlah diterima, foto nota, dan tanggal kedaluwarsa (terisi otomatis dari batas kedaluwarsa bahan, namun dapat diubah secara manual). Stok bertambah saat barang diterima.

**Waste, Spoilage & Expiry**
- Waste yang dicatat langsung mengurangi stok.
- Batch bahan yang sudah kedaluwarsa otomatis dicatat sebagai waste dengan alasan *Expired*.

**Opname**
- Sesi opname mingguan dibuat otomatis berisi seluruh bahan aktif.
- Kitchen atau Purchasing mengisi stok fisik semua bahan, lalu mengirimkannya ke Owner.
- Owner menyetujui (stok diperbarui sesuai hasil opname) atau menolak (sesi kembali ke draft dengan catatan, dapat diedit dan dikirim ulang).

## Teknologi

| Komponen | Teknologi |
|----------|-----------|
| Framework | Flutter (Dart) |
| Autentikasi | Firebase Authentication (email/password dan Google Sign-In) |
| Database | Cloud Firestore, dengan Firestore Security Rules per role dan per perusahaan |
| Penyimpanan foto | Cloudinary |
| Pengiriman OTP email | EmailJS |
| Scan QR / barcode | `mobile_scanner` |
| Notifikasi | `workmanager` + `flutter_local_notifications` |
| Lainnya | `image_picker`, `url_launcher`, `google_fonts`, `shared_preferences`, `http` |

## Struktur Folder

```
lib/
├── auth/          Login, daftar, verifikasi OTP, lupa password
├── owner/         Dashboard, item (bahan & menu), supplier, staff, aktivitas
├── purchasing/    Dashboard, stok, purchase order, terima, opname
├── kitchen/       Dashboard, stok, request restock, waste, opname, scan QR
├── kasir/         Dashboard, pilih menu, keranjang, transaksi, riwayat
├── models/        Model data (bahan, menu, PO, opname, waste, transaksi, dll.)
├── services/      Logika Firestore, autentikasi, OTP, upload foto, notifikasi
├── widgets/       Komponen UI bersama
├── constants/     Opsi kategori, satuan, dan konstanta lain
└── main.dart
```

## Cara Menjalankan

**Prasyarat:** Flutter SDK (proyek ini diuji dengan 3.35.3), Android Studio atau VS Code, dan perangkat/emulator Android.

1. Clone repositori, lalu pasang dependensi:
   ```bash
   flutter pub get
   ```
2. Hubungkan project Firebase (Authentication dan Cloud Firestore aktif), lalu buat konfigurasinya:
   ```bash
   flutterfire configure
   ```
3. Pasang Firestore Security Rules (`firebase_rule.txt`) di Firebase Console, bagian Firestore Database, tab Rules.
4. Isi konfigurasi layanan pihak ketiga:
    - `lib/services/cloudinary_service.dart`: *cloud name* dan *upload preset* Cloudinary.
    - `lib/services/otp_service.dart`: *service ID*, *template ID*, dan *public key* EmailJS.
5. Jalankan aplikasi:
   ```bash
   flutter run
   ```

**Catatan:** Agar pengecekan di latar belakang berjalan lancar, izinkan notifikasi saat diminta dan atur penggunaan baterai aplikasi ke "Tidak dibatasi" pada HP yang menghemat baterai secara agresif (misalnya Xiaomi, Oppo, dan Vivo). Notifikasi di latar belakang bisa terlambat beberapa menit.

## Kelompok 4

- **Anggun Dwikasih Mahrani** - 241402018
- **Enjely Margaret Sianturi** - 241402046
- **Dhaifina Raiqa Zahira** - 241402056
- **Davina Caecilia Marpaung** - 241402076
- **Jelita Amy Syafira Rangkuti** - 241402117