# InventoryPro — Manajemen Stok Barang

**Rancangan Fitur dan Sketsa Antarmuka Aplikasi**
Proyek Akhir Mobile Programming · Tema 8 · Bobot 30%

| Keterangan | Isi |
|---|---|
| Tema | Tema 8 InventoryPro (Manajemen Stok Barang) |
| Mata kuliah | Mobile Programming Proyek Akhir Semester (bobot 30%) |
| Program studi | Sistem Informasi, Fakultas Saintek, Unipdu Jombang |
| Nama kelompok | Kelompok 4 |
| Anggota | 1. Muhammad Vallentino Akbar (4124040)<br>2. Alfin Nur Hidayatulloh (4124026)<br>3. Hardiansyah (4124030) |
| Dosen pengampu | Muhammad Miftakhul Syaikhuddin M.Kom |

---

## 1. Gambaran Umum

InventoryPro adalah aplikasi mobile untuk mencatat dan memantau stok barang pada toko, gudang kecil, atau unit usaha. Pengguna dapat mendata barang beserta fotonya, mencatat stok masuk dan keluar, melihat laporan ringkas, dan menerima notifikasi saat stok mencapai batas minimum.

### 1.1 Tujuan

- Menggantikan pencatatan stok manual yang rawan salah hitung.
- Memberi peringatan dini sebelum barang habis.
- Menyediakan data yang tetap bisa diakses offline dan tersinkron ke cloud saat online.

### 1.2 Pengguna

| Peran | Hak akses |
|---|---|
| Admin | Mengelola barang, kategori, transaksi, laporan, dan pengaturan. |
| Staf gudang | Mencatat stok masuk/keluar dan melihat daftar barang (tanpa menghapus barang). |

> Bila waktu terbatas, cukup satu peran (Admin) dulu; peran Staf jadi pengembangan.

---

## 2. Daftar Fitur

### 2.1 Fitur Fungsional

Prioritas: **P1** wajib ada saat demo · **P2** sebaiknya ada · **P3** bonus.

| Kode | Fitur | Deskripsi | Prioritas |
|---|---|---|---|
| F01 | Registrasi & login | Daftar dan masuk dengan email/kata sandi (opsional Google). Sesi tersimpan. | P1 |
| F02 | Dashboard | Total barang, jumlah stok menipis, total masuk/keluar hari ini, pintasan transaksi. | P1 |
| F03 | Kelola barang (CRUD) | Tambah, lihat, ubah, hapus barang: nama, SKU, kategori, satuan, stok awal, stok minimum, lokasi rak. | P1 |
| F04 | Foto barang | Ambil foto dengan kamera (atau galeri) saat tambah/ubah barang. | P1 |
| F05 | Stok masuk | Catat penambahan stok: barang, jumlah, tanggal, catatan. Stok bertambah otomatis. | P1 |
| F06 | Stok keluar | Catat pengurangan stok dengan validasi agar tidak negatif. | P1 |
| F07 | Notifikasi stok menipis | Notifikasi lokal saat stok ≤ stok minimum, plus halaman daftar peringatan. | P1 |
| F08 | Laporan ringkas | Total masuk/keluar per periode, grafik batang, barang paling sering keluar. | P1 |
| F09 | Pencarian & filter | Cari berdasarkan nama/SKU; filter kategori atau status stok. | P2 |
| F10 | Riwayat mutasi | Daftar transaksi per barang di halaman detail. | P2 |
| F11 | Sinkronisasi cloud | Data lokal dikirim dan diambil dari Supabase. | P1 |
| F12 | Kategori barang | Tambah dan ubah kategori. | P2 |
| F13 | Ekspor laporan | Ekspor ke PDF atau bagikan lewat aplikasi lain. | P3 |
| F14 | Pindai barcode | Cari/isi SKU memakai kamera sebagai pemindai barcode. | P3 |

### 2.2 Pemetaan terhadap Ketentuan Wajib Proyek

| Ketentuan dosen | Implementasi di InventoryPro | Pertemuan |
|---|---|---|
| Integrasi REST API | Akses data cloud lewat REST API Supabase (PostgREST) memakai `dio`/`http`. Konfirmasi ke dosen apakah cukup atau perlu API publik tambahan. | 14 |
| Database lokal SQLite | Tabel barang, kategori, transaksi di `sqflite`; tetap berfungsi offline. | 13 |
| Autentikasi Login/Register | Supabase Auth (email/password). | 11 |
| State management GetX | Controller, binding, dan routing GetX di tiap modul. | 10–15 |
| Database cloud | Supabase (Postgres + Storage untuk foto). | 14 |
| Minimal 1 fitur device | Kamera via `image_picker`; tambahan notifikasi lokal. | 12 |
| Testing & dokumentasi | Unit test controller/repository, README, dokumen arsitektur. | 15 |

> Supabase disarankan karena storage foto dan database tersedia di paket gratis serta punya REST API otomatis. Firebase juga boleh bila kelompok lebih familiar.

---

## 3. Alur Pengguna

### 3.1 Alur Utama

1. Pengguna membuka aplikasi dan login atau mendaftar.
2. Dashboard menampilkan ringkasan stok dan peringatan stok menipis.
3. Pengguna menambah barang baru: isi data, ambil foto, simpan.
4. Saat barang datang: Transaksi Stok → Stok Masuk → pilih barang → isi jumlah → simpan.
5. Saat barang terjual/dipakai: pilih Stok Keluar dan simpan; sistem memvalidasi stok cukup.
6. Bila stok ≤ stok minimum, notifikasi muncul dan barang masuk daftar Notifikasi Stok.
7. Pengguna membuka Laporan untuk melihat ringkasan dan mengekspornya.
8. Data otomatis disinkronkan ke cloud saat online.

### 3.2 Aturan Bisnis Penting

- Stok tidak boleh negatif; transaksi keluar ditolak bila jumlah melebihi stok.
- Setiap perubahan stok harus tercatat sebagai transaksi, bukan mengubah angka stok langsung.
- Barang yang sudah punya riwayat transaksi dinonaktifkan (soft delete), bukan dihapus permanen.
- Notifikasi stok menipis dikirim sekali per barang sampai stok kembali di atas minimum.

---

## 4. Sketsa Antarmuka (Wireframe)

Sketsa low-fidelity sebagai acuan bersama. Warna, ikon, dan tipografi final boleh disesuaikan; susunan elemen dan alur dipertahankan. Gambar ada di folder `wireframe/` (letakkan sefolder dengan file ini agar tampil).

| Layar 1 Login / Register | Layar 2 Beranda | Layar 3 Daftar Barang |
|:---:|:---:|:---:|
| <img src="https://i.ibb.co.com/gFBr4dV8/Login.png" width="220"> | <img src="https://i.ibb.co.com/216TKfk5/beranda.png" width="220"> | <img src="https://i.ibb.co.com/FbMyTZ8F/daftarbarang.png" width="220"> |
| Masuk atau daftar akun | Ringkasan stok, aksi cepat, perlu restock | Cari, filter, lihat stok tiap barang |

| Layar 4 Tambah/Edit Barang | Layar 5 Transaksi Stok | Layar 6 Laporan |
|:---:|:---:|:---:|
| <img src="https://i.ibb.co.com/qMjz1qy6/tambaheditbarang.png" width="220"> | <img src="https://i.ibb.co.com/5gYMJmgD/transaksistok.png" width="220"> | <img src="https://i.ibb.co.com/zH4f5V99/laporan.png" width="220"> |
| Input data + foto kamera | Catat stok masuk/keluar | Mutasi per periode + ekspor |

| Layar 7 Notifikasi Stok | Layar 8 Profil & Pengaturan | Layar 9 Detail Barang |
|:---:|:---:|:---:|
| <img src="https://i.ibb.co.com/4wxQLsr1/Notifikasi-Stok-Menipis.png" width="220"> | <img src="https://i.ibb.co.com/gM333Ng1/Layar-8-Profil-Pengaturan.png" width="220"> | <img src="https://i.ibb.co.com/vxYKyZ62/Detail-Barang.png" width="220"> |
| Daftar peringatan stok menipis | Sinkronisasi, notifikasi, logout | Info barang + riwayat mutasi |

### 4.1 Struktur Navigasi

Bottom navigation dengan lima tab; halaman lain dibuka sebagai halaman turunan lewat routing GetX.

| Tab / Rute | Halaman terkait |
|---|---|
| Login (rute awal) | Login ⇄ Register. Setelah berhasil menuju Beranda. |
| Beranda | Dashboard → Notifikasi Stok, pintasan ke Stok Masuk/Keluar. |
| Barang | Daftar Barang → Detail Barang → Tambah/Edit Barang (kamera). |
| Stok | Transaksi Stok (toggle Masuk / Keluar). |
| Laporan | Laporan ringkas dan ekspor. |
| Profil | Pengaturan, sinkronisasi, kategori, logout. |

### 4.2 Komponen UI yang Dipakai Ulang

- Kartu ringkasan (angka + label) untuk dashboard dan laporan.
- Item barang (foto, nama, SKU, badge stok) untuk daftar dan restock.
- Badge status stok: hijau = aman, oranye = menipis.
- Tombol utama (biru), tombol sekunder (outline), input berlabel.
- State kosong, loading, dan error pada setiap daftar.

---

## 5. Rancangan Data

### 5.1 Tabel SQLite

| Tabel | Kolom utama | Keterangan |
|---|---|---|
| `users` | id, email, nama, role | Profil pengguna (auth dikelola Supabase). |
| `categories` | id, nama | Kategori barang. |
| `items` | id, sku, nama, category_id, satuan, stok, stok_min, lokasi, foto_path, foto_url, is_active, updated_at, synced | Data barang; `synced` menandai sudah/belum dikirim ke cloud. |
| `stock_transactions` | id, item_id, tipe (IN/OUT), jumlah, tanggal, catatan, user_id, synced | Riwayat mutasi stok. |

### 5.2 Relasi

- `categories` 1 — N `items`
- `items` 1 — N `stock_transactions`
- `users` 1 — N `stock_transactions`

### 5.3 Strategi Sinkronisasi

- Semua perubahan ditulis ke SQLite lebih dulu (cepat dan bisa offline).
- Baris dengan `synced = 0` dikirim ke Supabase saat online, lalu ditandai `synced = 1`.
- Foto diunggah ke Supabase Storage; URL disimpan di `foto_url`.
- Bila konflik, data dengan `updated_at` terbaru dipakai.

---

## 6. Arsitektur dan Teknologi

### 6.1 Paket Flutter yang Disarankan

| Paket | Fungsi |
|---|---|
| `get` | State management, routing, dependency injection (GetX). |
| `sqflite`, `path` | Database lokal SQLite. |
| `dio` / `http` | Pemanggilan REST API. |
| `supabase_flutter` | Autentikasi, database cloud, storage foto. |
| `image_picker` | Kamera/galeri. |
| `flutter_local_notifications` | Notifikasi stok menipis. |
| `fl_chart` | Grafik batang laporan. |
| `intl` | Format tanggal dan angka. |
| `pdf`, `share_plus` (opsional) | Ekspor dan bagikan laporan. |

### 6.2 Struktur Folder (GetX per Modul)

```text
lib/
├── main.dart
├── app/
│   ├── routes/            (app_pages.dart, app_routes.dart)
│   ├── bindings/          (initial_binding.dart)
│   └── theme/             (app_theme.dart)
├── data/
│   ├── models/            (item, category, stock_transaction, user)
│   ├── local/             (database_helper.dart -> SQLite)
│   ├── remote/            (api_service.dart, supabase_service.dart)
│   └── repositories/      (item_repo, transaction_repo, sync_repo)
├── modules/
│   ├── auth/              (controller, view, binding)
│   ├── dashboard/
│   ├── items/             (list, detail, form + kamera)
│   ├── transactions/      (stok masuk / keluar)
│   ├── reports/
│   ├── notifications/
│   └── profile/
└── core/
    ├── services/          (notification_service, camera_service)
    ├── utils/             (formatter, validator)
    └── widgets/           (komponen UI reusable)
test/                      (unit test controller & repository)
```

Alur data: **View → Controller (GetX) → Repository → SQLite / REST API**. View tidak boleh mengakses database langsung.

---

## 7. Rencana Pengerjaan dan Pembagian Tugas

### 7.1 Milestone

| Pertemuan | Pekerjaan InventoryPro | Output |
|---|---|---|
| 10 | Kelompok & tema fixed; wireframe dan navigasi (dokumen ini); setup proyek GetX dan routing. | Proposal 1 halaman |
| 11 | Login/Register dan proteksi rute. | Modul autentikasi berfungsi |
| 12 | Kamera pada form barang; notifikasi lokal dasar. | Fitur device berfungsi |
| 13 | CRUD barang, kategori, transaksi di SQLite; logika stok masuk/keluar. | CRUD lokal berfungsi |
| 14 | Sinkronisasi Supabase dan REST API; upload foto. | Data cloud berfungsi |
| 15 | Laporan, testing, perbaikan bug, build release. | APK siap demo |
| UAS | Presentasi dan demo; tiap anggota menjelaskan modulnya. | Nilai final |

### 7.2 Usulan Pembagian Peran (4 Anggota)

| Peran | Tanggung jawab modul | Anggota |
|---|---|---|
| Anggota 1 — Auth & Profil | Login/Register, sesi, profil dan pengaturan. | [isi nama] |
| Anggota 2 — Barang & Kamera | CRUD barang, kategori, foto kamera, detail barang. | [isi nama] |
| Anggota 3 — Transaksi & Notifikasi | Stok masuk/keluar, riwayat mutasi, notifikasi stok menipis. | [isi nama] |
| Anggota 4 — Data, Laporan & Dokumen | SQLite helper, sinkronisasi cloud, laporan, testing, dokumentasi. | [isi nama] |

> Untuk kelompok 3 orang, gabungkan peran 3 dan 4. Pastikan setiap anggota paham seluruh alur karena akan ditanya saat UAS.

---

## 8. Checklist Deliverable

- [ ] Source code lengkap di GitHub/GitLab, rapi per modul
- [ ] File build (`.apk`) untuk demo
- [ ] Dokumentasi: deskripsi, arsitektur, cara menjalankan, pembagian tugas
- [ ] Presentasi dan demo UAS
- [ ] Semua fitur wajib berfungsi: Auth, API, SQLite, Cloud, GetX, Kamera

### Strategi terhadap Rubrik Penilaian

| Kriteria | Bobot | Strategi di InventoryPro |
|---|---|---|
| Kelengkapan fitur wajib | 30 | Kerjakan seluruh fitur P1 lebih dulu. |
| Kualitas kode & arsitektur | 20 | Ikuti struktur folder per modul dan penamaan konsisten. |
| UI/UX | 15 | Komponen reusable dan badge status stok yang jelas. |
| Dokumentasi | 15 | Perbarui README dan dokumen ini tiap milestone. |
| Presentasi & pemahaman individu | 20 | Tiap anggota latihan menjelaskan modul miliknya. |
