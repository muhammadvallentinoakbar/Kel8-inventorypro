# InventoryPro — Manajemen Stok Barang

Aplikasi Flutter manajemen inventaris dan stok barang berbasis **GetX**, **SQLite offline-first**, dan **Supabase** (Auth, PostgreSQL, Storage, serta RPC atomik & idempoten).

---

## Fitur Aplikasi

1. **Autentikasi & Proteksi Rute (`AuthMiddleware`, `GuestMiddleware`)**
   - Registrasi dan Login email/password via Supabase Auth.
   - Sesi login persisten dan proteksi halaman sebelum login.
   - Logout aman dengan pembersihan state memori tanpa menghapus data lokal user.
2. **Dashboard Ringkas**
   - Ringkasan KPI: Total Produk, Total Stok Tersedia, Barang Masuk Hari Ini, Barang Keluar Hari Ini, dan Stok Menipis.
   - Status koneksi (Online/Offline) dan jumlah antrean sinkronisasi.
   - Daftar barang perlu perhatian stok, barang terbaru, dan pintasan aksi cepat.
3. **CRUD Barang & Kategori (Offline-First)**
   - Tambah, edit, cari (nama/SKU), filter kategori, dan filter status stok (`Semua Status`, `Stok Aman`, `Stok Menipis`).
   - Tambah kategori baru langsung dari form barang.
   - Soft delete (`is_active = false`) otomatis bila barang sudah memiliki riwayat transaksi; hapus permanen bila belum memiliki transaksi.
   - Riwayat mutasi per barang pada halaman Detail Barang.
4. **Foto Barang (Kamera/Galeri & Sinkronisasi Storage)**
   - Ambil foto dari kamera atau pilih dari galeri (validasi format JPG/PNG/WEBP dan ukuran maks. 5 MB).
   - Foto disimpan secara lokal terlebih dahulu agar tetap tampil saat offline dan aman bila upload gagal.
   - Diunggah otomatis ke Supabase Storage bucket `item-images`; file lokal baru dihapus setelah upload dan pembaruan tabel `items` di cloud berhasil.
5. **Transaksi Stok Masuk (`IN`) & Stok Keluar (`OUT`)**
   - Dicatat secara atomik ke SQLite terlebih dahulu dengan UUID v4 stabil dan validasi stok tidak boleh negatif.
   - Disinkronkan secara idempoten melalui RPC PostgreSQL `record_stock_transaction(..., p_id)`.
   - Riwayat transaksi dengan filter jenis (`IN`/`OUT`), tanggal, pencarian nama/SKU, dan status `Belum Sync`.
6. **Notifikasi Stok Menipis**
   - Deteksi otomatis saat `stock <= min_stock`.
   - Mencegah notifikasi berulang per barang sampai stok kembali di atas minimum setelah restock.
   - Dukungan notifikasi lokal (`flutter_local_notifications`) pada Android dan Web Notification API / fallback in-app.
7. **Laporan & Ekspor PDF**
   - Filter periode (`Hari Ini`, `Minggu Ini`, `Bulan Ini`, `Tahun Ini`, `Rentang Khusus`).
   - Grafik batang perbandingan stok masuk dan keluar (`fl_chart`), daftar barang paling sering keluar, dan ekspor/bagikan PDF.
8. **Sinkronisasi SQLite & Supabase + Halaman Profil & Pengaturan**
   - Sinkronisasi otomatis saat aplikasi dibuka, saat koneksi internet kembali tersedia, serta retry terjadwal untuk data gagal.
   - Tombol **Sinkronisasi Sekarang** pada halaman **Profil & Pengaturan** (`/profile`).
   - Menampilkan status koneksi, status sinkronisasi, waktu sinkronisasi terakhir, jumlah antrean (`synced = 0`), statistik berhasil/gagal, serta catatan konflik data.

---

## Teknologi yang Digunakan

- **Flutter** (`^3.13.5` Dart SDK, terverifikasi pada Flutter `3.47.7`)
- **GetX** (`get`) — State management, Dependency Injection, Routing & Middleware
- **SQLite** (`sqflite`, `path`, `path_provider`) — Penyimpanan lokal offline-first (Android/iOS/Desktop) + `WebLocalInventoryStore` kompatibel Flutter Web
- **Supabase** (`supabase_flutter`) — Auth, PostgreSQL REST/RPC, Storage
- **Konektivitas** (`connectivity_plus`) — Deteksi perubahan status jaringan
- **Kamera & Media** (`image_picker`) — Ambil foto dari kamera/galeri
- **Notifikasi** (`flutter_local_notifications`, `shared_preferences`)
- **Grafik & PDF** (`fl_chart`, `pdf`, `share_plus`, `intl`, `uuid`)
- **Pengujian** (`flutter_test`, `sqflite_common_ffi`)

---

## Struktur Folder

```text
lib/
├── main.dart
├── app/
│   ├── middlewares/
│   │   └── auth_middleware.dart          # AuthMiddleware & GuestMiddleware
│   └── routes/
│       ├── app_routes.dart
│       └── app_pages.dart
├── core/
│   ├── config/
│   │   └── supabase_config.dart          # URL & Publishable Key (tanpa secret key)
│   └── theme/
│       └── inventory_palette.dart
├── data/
│   ├── local/
│   │   ├── local_inventory_store.dart    # Kontrak penyimpanan lokal
│   │   ├── database_helper.dart          # Implementasi SQLite (sqflite)
│   │   ├── web_local_store.dart          # Fallback kompatibel Flutter Web
│   │   └── local_store_factory.dart
│   ├── models/                           # Category, Item, StockTransaction, Report, LowStock, Sync
│   ├── remote/
│   │   └── supabase_service.dart
│   ├── repositories/                     # Item, StockTransaction, Report, Notification, Sync
│   └── services/                         # Connectivity, ImagePicker, LocalImageStorage, Notification, ReportPdf
├── modules/
│   ├── auth/                             # Login & Register
│   ├── dashboard/                        # Dashboard utama
│   ├── items/                            # Daftar, Detail, Form + Kamera
│   ├── notifications/                    # Peringatan stok menipis
│   ├── profile/                          # Profil, status sync, konflik & pengaturan
│   ├── reports/                          # Ringkasan, grafik & PDF
│   ├── sync/                             # SyncController & SyncBinding
│   └── transactions/                     # Form IN/OUT & Riwayat transaksi
└── widgets/
    └── item_image_box.dart               # Preview memory, foto lokal, dan URL cloud

supabase/
├── schema_items_categories.sql           # Tabel categories, items, RLS, dan bucket Storage
├── schema_stock_transactions.sql         # Tabel stock_transactions, RLS, dan RPC idempoten
└── seed_dummy_items.sql                  # Opsional data contoh untuk pengujian

test/
├── auth_and_profile_test.dart            # Pengujian AuthMiddleware & ProfilePage/Sync UI
├── low_stock_notification_test.dart      # Pengujian deteksi & anti-duplikat notifikasi
├── report_logic_test.dart                # Pengujian periode, agregasi laporan & PDF
├── sync_offline_test.dart                # Pengujian SQLite FFI, upload foto, konflik, idempotensi, auto-sync
└── widget_test.dart                      # Pengujian UI & controller Auth, Items, dan Transactions
```

---

## Cara Instalasi

1. Pastikan Flutter SDK telah terpasang (`flutter --version`).
2. Masuk ke direktori proyek dan instal dependensi:
   ```bash
   flutter pub get
   ```

---

## Konfigurasi Supabase

1. Buka **Supabase Dashboard → SQL Editor** pada proyek Supabase Anda.
2. Jalankan file SQL berikut secara berurutan:
   - [`supabase/schema_items_categories.sql`](supabase/schema_items_categories.sql) (membuat tabel `categories`, `items`, trigger `updated_at`, kebijakan RLS, dan bucket Storage `item-images`).
   - [`supabase/schema_stock_transactions.sql`](supabase/schema_stock_transactions.sql) (membuat tabel `stock_transactions`, RLS, dan fungsi RPC atomik & idempoten `record_stock_transaction(..., p_id)`).
3. *(Opsional)* Jika ingin mengisi contoh data awal setelah akun terdaftar, jalankan [`supabase/seed_dummy_items.sql`](supabase/seed_dummy_items.sql).
4. Konfigurasi URL dan Publishable Key berada di [`lib/core/config/supabase_config.dart`](lib/core/config/supabase_config.dart) dan dapat dioverride saat build/run menggunakan `--dart-define`:
   ```bash
   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
   ```
   > **Keamanan:** Jangan pernah menaruh `service_role` atau Secret Key di aplikasi Flutter. Seluruh akses tabel dan Storage dilindungi oleh Row Level Security (RLS) berbasis `auth.uid()`.

---

## Cara Menjalankan Aplikasi

- **Android (dengan perangkat/emulator terhubung):**
  ```bash
  flutter run
  ```
- **Flutter Web (Chrome):**
  ```bash
  flutter run -d chrome
  ```

---

## Cara Menjalankan Pengujian

1. Jalankan analisis statis kode:
   ```bash
   flutter analyze
   ```
2. Jalankan seluruh unit test & widget test:
   ```bash
   flutter test
   ```

---

## Cara Build APK Release

Pastikan Android SDK (`ANDROID_HOME`) telah terpasang, lalu jalankan:

```bash
flutter build apk --release
```

File APK hasil build akan berada di:
`build/app/outputs/flutter-apk/app-release.apk`

Untuk build Flutter Web:
```bash
flutter build web
```

---

## Struktur Database

### 1. Database Lokal SQLite (`inventory_pro.db`)

| Tabel | Kolom Utama | Keterangan |
|---|---|---|
| `users` | `id`, `email`, `full_name`, `role`, `updated_at`, `synced` | Cache profil pengguna terautentikasi dari Supabase Auth. |
| `categories` | `id`, `user_id`, `name`, `description`, `created_at`, `updated_at`, `is_deleted`, `synced` | Kategori barang milik pengguna (`synced = 0` jika belum dikirim ke cloud). |
| `items` | `id`, `user_id`, `category_id`, `category_name`, `name`, `sku`, `unit`, `stock`, `min_stock`, `rack_location`, `image_url`, `local_image_path`, `pending_image_delete`, `is_active`, `has_transactions`, `is_deleted`, `created_at`, `updated_at`, `synced`, `sync_error` | Data barang dan path foto lokal sementara sebelum terunggah ke Storage. |
| `stock_transactions` | `id`, `item_id`, `user_id`, `tipe`, `jumlah`, `tanggal`, `catatan`, `user_name`, `created_at`, `updated_at`, `synced`, `sync_error` | Riwayat mutasi stok (`IN`/`OUT`) dengan ID UUID stabil. |
| `sync_conflicts` | `id`, `user_id`, `entity_type`, `entity_id`, `entity_label`, `conflict_type`, `local_updated_at`, `remote_updated_at`, `resolution`, `message`, `resolved`, `created_at` | Log konflik sinkronisasi dan konflik yang memerlukan peninjauan manual. |

### 2. Database Cloud Supabase (PostgreSQL)

- `public.categories` (1 — N ke `public.items`)
- `public.items` (1 — N ke `public.stock_transactions`)
- `public.stock_transactions` (diisi melalui RPC `public.record_stock_transaction`)
- `storage.objects` pada bucket `item-images` (folder per `auth.uid()`)

---

## Penjelasan Mekanisme Sinkronisasi

1. **Offline-First Write (`synced = 0`):**
   Setiap penambahan/perubahan kategori, barang, foto, dan transaksi stok ditulis ke SQLite terlebih dahulu dengan `synced = 0` dan ID UUID v4 yang stabil.
2. **Urutan Push Relasional:**
   Saat online, `SyncRepository` menjalankan sinkronisasi secara berurutan: **Categories → Items (+ Upload Foto Storage) → Stock Transactions**, dengan *mutex lock* agar proses sinkronisasi tidak berjalan bersamaan dan tidak menimbulkan data ganda.
3. **Sinkronisasi Foto Barang Aman:**
   Foto lokal dari `local_image_path` diunggah ke Supabase Storage bucket `item-images`, lalu `image_url` disimpan ke tabel `items` di Supabase. File lokal **tidak dihapus** jika upload atau update database gagal, sehingga selalu siap dicoba ulang.
4. **Idempotensi Transaksi Stok:**
   Setiap transaksi stok memiliki UUID tetap (`p_id`). Sebelum memanggil RPC `record_stock_transaction`, klien memeriksa keberadaan `id` di server dan RPC PostgreSQL memeriksa `p_id` (`ON CONFLICT (id) DO NOTHING`), sehingga pengiriman ulang akibat timeout jaringan tidak akan memotong atau menambah stok dua kali.
5. **Penanganan Konflik Data (`updated_at`):**
   - Jika `updated_at` di server lebih baru daripada lokal, perubahan lama di lokal **tidak menimpa** data server yang lebih baru (`remote_wins`) dan dicatat di `sync_conflicts`.
   - Tabrakan SKU unik atau transaksi keluar yang ditolak server karena stok tidak mencukupi dicatat sebagai konflik `manual_required` dan ditampilkan di halaman **Profil & Pengaturan**.
6. **Sinkronisasi Otomatis & Manual:**
   Berjalan otomatis saat aplikasi dibuka, saat `ConnectivityService` mendeteksi internet kembali tersedia, melalui retry berkala untuk data gagal, serta secara manual melalui tombol **Sinkronisasi Sekarang**.
