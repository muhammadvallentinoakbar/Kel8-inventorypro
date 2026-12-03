**RANCANGAN FITUR APLIKASI**

**InventoryPro**

*Manajemen Stok Barang*

Proyek Akhir Mobile Programming

Program Studi Sistem Informasi, Fakultas Sains dan Teknologi

Universitas Pesantren Tinggi Darul Ulum Jombang

| Keterangan | Isian |
|------------|-------|
| Tema | Tema 8, InventoryPro: Manajemen Stok Barang |
| Kelompok | 8 |
| Anggota | 1. Muhammad Vallentino Akbar<br>2. Alfin nur hidayatulloh<br>3. Hardiansyah |
| Framework | Flutter dengan state management GetX |

# 1. Gambaran Umum

InventoryPro adalah aplikasi Android berbasis Flutter untuk mencatat dan memantau stok barang di toko, warung, atau gudang kecil. Banyak usaha kecil masih mencatat stok di buku tulis. Akibatnya data sering salah hitung, dan pemilik baru tahu sebuah barang habis ketika pembeli sudah menanyakannya. InventoryPro memindahkan pencatatan itu ke ponsel supaya setiap barang yang masuk dan keluar tercatat rapi dan jumlah stok selalu bisa dicek.

Fitur inti yang diminta pada tema ini ada empat: pencatatan stok masuk dan keluar, foto barang memakai kamera, laporan ringkas, dan notifikasi ketika stok menipis. Keempat fitur itu dibangun di atas syarat wajib proyek akhir, yaitu integrasi REST API, SQLite, autentikasi, GetX, database cloud, dan minimal satu fitur device. Dokumen ini menjelaskan semuanya satu per satu supaya kelompok punya gambaran yang jelas sebelum mulai membuat kode.

# 2. Pengguna dan Hak Akses

Aplikasi dirancang untuk dua jenis pengguna. Admin adalah pemilik usaha. Admin boleh mengelola data barang dan kategori, mencatat transaksi stok, melihat seluruh laporan, dan mengatur akun staf. Staf adalah karyawan yang bertugas di lapangan. Staf boleh melihat daftar barang, mencatat stok masuk dan stok keluar, serta memotret barang, tetapi tidak boleh menghapus barang dan tidak boleh membuka laporan keuntungan.

Pembagian dua peran ini bersifat saran. Kalau waktu pengerjaan terasa sempit, kelompok boleh memakai satu peran saja, yaitu pengguna yang punya akses penuh, lalu menambah peran kedua di akhir kalau masih sempat.

# 3. Penjelasan Fitur

## 3.1 Login dan Register

Pengguna membuat akun dengan nama, email, dan kata sandi, lalu masuk memakai email dan kata sandi tersebut. Autentikasi dijalankan lewat Firebase Authentication atau Supabase Auth, sesuai layanan cloud yang dipilih kelompok. Setelah berhasil masuk, sesi disimpan di perangkat sehingga pengguna tidak perlu login ulang setiap membuka aplikasi. Tombol keluar tersedia di halaman profil. Validasi form meliputi email harus berformat benar, kata sandi minimal enam karakter, dan semua kolom wajib diisi.

## 3.2 Data Barang

Ini adalah fitur dasar tempat semua barang disimpan. Pengguna bisa menambah, melihat, mengubah, dan menghapus barang. Setiap barang memiliki kode barang, nama, kategori, satuan (misalnya pcs, dus, atau kg), harga beli, harga jual, jumlah stok saat ini, batas stok minimum, dan foto. Daftar barang dilengkapi kolom pencarian berdasarkan nama atau kode, serta filter berdasarkan kategori. Barang yang sudah punya riwayat transaksi sebaiknya tidak dihapus permanen, tetapi ditandai nonaktif, supaya laporan lama tetap benar.

## 3.3 Stok Masuk

Fitur ini dipakai ketika barang baru datang dari pemasok. Pengguna memilih barang, mengisi jumlah yang masuk, tanggal, nama pemasok, dan catatan bila perlu. Setelah disimpan, stok barang bertambah sesuai jumlah yang dimasukkan dan transaksi tercatat di riwayat. Tanggal terisi otomatis dengan hari ini tetapi masih bisa diganti, karena kadang pencatatan dilakukan terlambat.

## 3.4 Stok Keluar

Fitur ini dipakai ketika barang terjual, rusak, atau dipakai sendiri. Pengguna memilih barang, mengisi jumlah yang keluar, tanggal, dan alasan keluarnya. Aplikasi menolak transaksi bila jumlah yang keluar lebih besar daripada stok yang ada, jadi stok tidak pernah bernilai negatif. Setelah disimpan, stok berkurang dan aplikasi langsung memeriksa apakah stok sudah menyentuh batas minimum.

## 3.5 Foto Barang dengan Kamera

Ini fitur device yang menjadi syarat wajib. Saat menambah atau mengubah barang, pengguna bisa memotret barang langsung memakai kamera ponsel, atau memilih foto dari galeri. Foto dikompres dulu supaya ukurannya kecil, lalu disimpan di penyimpanan lokal dan diunggah ke cloud storage. Foto tampil di daftar barang dan di halaman detail, sehingga staf bisa mengenali barang dengan cepat tanpa harus membaca kodenya. Aplikasi perlu meminta izin kamera, dan harus tetap berjalan wajar kalau pengguna menolak izin itu, misalnya dengan menampilkan gambar pengganti.

## 3.6 Laporan Ringkas

Halaman laporan merangkum kondisi stok dalam satu layar. Isinya adalah jumlah jenis barang, total nilai stok, jumlah barang masuk dan keluar pada periode yang dipilih (hari ini, minggu ini, bulan ini, atau rentang tanggal sendiri), lima barang yang paling banyak keluar, dan daftar barang yang stoknya menipis. Di bawahnya ada riwayat transaksi lengkap yang bisa disaring berdasarkan jenis transaksi dan tanggal. Grafik batang sederhana untuk membandingkan stok masuk dan keluar boleh ditambahkan kalau waktu cukup. Perhitungan laporan diambil dari data SQLite sehingga tetap bisa dibuka tanpa internet.

## 3.7 Notifikasi Stok Menipis

Setiap barang punya batas stok minimum. Begitu stok setelah transaksi sama dengan atau lebih kecil dari batas itu, aplikasi menampilkan notifikasi lokal berisi nama barang dan sisa stoknya, misalnya "Stok Gula Pasir 1 kg tinggal 4 pcs". Notifikasi bisa diketuk dan langsung membuka halaman detail barang tersebut. Selain notifikasi, barang yang menipis diberi tanda warna merah di daftar barang dan ditampilkan di bagian atas halaman beranda. Untuk versi dasar, notifikasi lokal sudah cukup. Kalau kelompok ingin menambah tantangan, pengiriman notifikasi bisa dihubungkan dengan Firebase Cloud Messaging.

## 3.8 Sinkronisasi Data dan Mode Offline

Semua data utama disimpan dulu di SQLite supaya aplikasi tetap bisa dipakai di gudang atau toko yang sinyalnya jelek. Ketika koneksi tersedia, data dikirim ke Firebase atau Supabase dan data terbaru dari cloud diambil. Setiap baris data lokal diberi penanda status sinkron (sudah atau belum) dan waktu perubahan terakhir. Bila data yang sama berubah di dua tempat, aturan paling sederhana adalah data dengan waktu perubahan terbaru yang dipakai.

## 3.9 REST API

Syarat wajib meminta integrasi REST API, dan InventoryPro punya satu tempat yang cocok untuk itu. Usulannya adalah memakai Open Food Facts API untuk mengisi nama dan merek barang secara otomatis ketika pengguna memasukkan atau memindai nomor barcode produk kemasan. Aplikasi mengirim permintaan GET ke API dengan nomor barcode, lalu hasilnya mengisi form tambah barang. Kalau produk tidak ditemukan, pengguna tinggal mengisi manual. Pilihan lain yang lebih sederhana adalah mengambil kurs atau data pendukung dari API publik, atau memakai REST API bawaan Supabase untuk mengakses tabel. Sebaiknya kelompok mengonfirmasi pilihan ini ke dosen karena penilaian REST API ikut masuk dalam kelengkapan fitur wajib.

## 3.10 Fitur Tambahan (Opsional)

Bila semua fitur wajib sudah selesai dan waktu masih ada, beberapa tambahan bisa dipertimbangkan. Pertama, pemindaian barcode memakai kamera untuk mencari barang. Kedua, ekspor laporan ke file PDF atau CSV. Ketiga, mode gelap. Fitur-fitur ini tidak wajib, jadi jangan dikerjakan sebelum bagian utama stabil.

# 4. Kesesuaian dengan Syarat Wajib Proyek

Tabel berikut mencocokkan setiap syarat wajib dari dosen dengan bagian aplikasi yang memenuhinya.

| **Syarat wajib**        | **Penerapan di InventoryPro**                                                                                           |
|-------------------------|-------------------------------------------------------------------------------------------------------------------------|
| Integrasi REST API      | Pengambilan data produk dari Open Food Facts berdasarkan barcode untuk mengisi form barang.                             |
| Database lokal SQLite   | Tabel barang, kategori, dan transaksi stok disimpan di perangkat memakai paket sqflite. Laporan dihitung dari data ini. |
| Autentikasi             | Login dan register lewat Firebase Authentication atau Supabase Auth, lengkap dengan penyimpanan sesi.                   |
| State management GetX   | Controller untuk auth, barang, transaksi, dan laporan. Navigasi antarhalaman memakai routing GetX.                      |
| Database cloud          | Data barang, transaksi, dan foto disinkronkan ke Firebase (Firestore dan Storage) atau Supabase.                        |
| Fitur device            | Kamera untuk foto barang, ditambah notifikasi lokal untuk peringatan stok menipis.                                      |
| Testing dan dokumentasi | Unit test untuk logika stok, widget test untuk form login, dan dokumentasi cara menjalankan aplikasi.                   |

# 5. Alur Penggunaan Aplikasi

Pengguna membuka aplikasi dan masuk lewat halaman login. Pengguna baru mendaftar dulu. Setelah masuk, pengguna melihat beranda yang menampilkan ringkasan stok dan daftar barang yang hampir habis. Dari beranda, pengguna bisa membuka daftar barang untuk menambah barang baru lengkap dengan fotonya.

Ketika barang datang, pengguna membuka menu stok masuk, memilih barang, mengisi jumlah, lalu menyimpan. Ketika barang terjual, pengguna membuka menu stok keluar dan melakukan hal yang sama. Setiap kali transaksi disimpan, jumlah stok diperbarui di SQLite, lalu data dikirim ke cloud bila ada internet. Jika stok hasil transaksi sudah mencapai batas minimum, notifikasi muncul. Di akhir hari atau akhir pekan, pemilik membuka halaman laporan untuk melihat ringkasan pergerakan stok.

# 6. Daftar Halaman

| **Halaman**            | **Isi**                                                                                      |
|------------------------|----------------------------------------------------------------------------------------------|
| Splash                 | Logo aplikasi, memeriksa apakah sesi login masih ada lalu mengarahkan ke login atau beranda. |
| Login dan Register     | Form masuk dan form pendaftaran akun.                                                        |
| Beranda                | Ringkasan jumlah barang, total stok, dan daftar barang yang stoknya menipis.                 |
| Daftar Barang          | Semua barang dengan foto kecil, nama, dan stok. Ada kolom cari dan filter kategori.          |
| Detail Barang          | Informasi lengkap barang, foto besar, dan riwayat transaksi barang itu.                      |
| Tambah dan Ubah Barang | Form data barang, tombol ambil foto, dan isian barcode.                                      |
| Stok Masuk             | Form pencatatan barang masuk.                                                                |
| Stok Keluar            | Form pencatatan barang keluar dengan validasi jumlah.                                        |
| Riwayat Transaksi      | Semua transaksi dengan filter jenis dan tanggal.                                             |
| Laporan                | Ringkasan periode, barang paling banyak keluar, dan grafik bila ada.                         |
| Profil dan Pengaturan  | Data akun, pengaturan batas notifikasi, dan tombol keluar.                                   |

# 7. Rancangan Database

Struktur tabel di SQLite dan koleksi di cloud dibuat sama supaya sinkronisasi mudah. Tabel utama ada empat.

## 7.1 Tabel pengguna

| **Kolom** | **Tipe** | **Keterangan**              |
|-----------|----------|-----------------------------|
| id        | Teks     | ID dari layanan autentikasi |
| nama      | Teks     | Nama pengguna               |
| email     | Teks     | Email untuk login           |
| peran     | Teks     | admin atau staf             |

## 7.2 Tabel kategori

| **Kolom** | **Tipe** | **Keterangan**                                  |
|-----------|----------|-------------------------------------------------|
| id        | Teks     | Kunci utama                                     |
| nama      | Teks     | Nama kategori, misalnya Minuman atau Alat Tulis |

## 7.3 Tabel barang

| **Kolom**    | **Tipe** | **Keterangan**                      |
|--------------|----------|-------------------------------------|
| id           | Teks     | Kunci utama                         |
| kode         | Teks     | Kode atau barcode barang            |
| nama         | Teks     | Nama barang                         |
| kategori_id  | Teks     | Mengacu ke tabel kategori           |
| satuan       | Teks     | pcs, dus, kg, dan sebagainya        |
| harga_beli   | Angka    | Harga beli per satuan               |
| harga_jual   | Angka    | Harga jual per satuan               |
| stok         | Angka    | Jumlah stok saat ini                |
| stok_minimum | Angka    | Batas untuk notifikasi stok menipis |
| foto_path    | Teks     | Lokasi foto di perangkat            |
| foto_url     | Teks     | Alamat foto di cloud                |
| aktif        | Angka    | 1 bila aktif, 0 bila dinonaktifkan  |
| updated_at   | Teks     | Waktu perubahan terakhir            |
| synced       | Angka    | 1 bila sudah tersinkron ke cloud    |

## 7.4 Tabel transaksi stok

| **Kolom**    | **Tipe** | **Keterangan**                       |
|--------------|----------|--------------------------------------|
| id           | Teks     | Kunci utama                          |
| barang_id    | Teks     | Mengacu ke tabel barang              |
| jenis        | Teks     | masuk atau keluar                    |
| jumlah       | Angka    | Banyaknya barang pada transaksi      |
| stok_sebelum | Angka    | Stok sebelum transaksi               |
| stok_sesudah | Angka    | Stok sesudah transaksi               |
| tanggal      | Teks     | Tanggal transaksi                    |
| keterangan   | Teks     | Pemasok, alasan keluar, atau catatan |
| user_id      | Teks     | Pengguna yang mencatat               |
| synced       | Angka    | 1 bila sudah tersinkron ke cloud     |

# 8. Aturan Penting dalam Aplikasi

Ada beberapa aturan yang perlu dijaga supaya data tetap benar. Stok tidak boleh negatif, jadi transaksi keluar ditolak bila jumlahnya melebihi stok. Setiap transaksi menyimpan stok sebelum dan sesudahnya, sehingga riwayat bisa ditelusuri kalau ada selisih. Perubahan stok dan pencatatan transaksi harus berhasil bersamaan, jadi keduanya dimasukkan dalam satu transaksi database SQLite. Barang yang sudah punya riwayat tidak dihapus permanen. Notifikasi stok menipis hanya dikirim ketika stok baru menyentuh batas minimum, supaya pengguna tidak dibanjiri notifikasi yang sama setiap kali membuka aplikasi.

# 9. Struktur Folder Proyek

Struktur berikut memisahkan kode per modul supaya pembagian tugas anggota jelas dan penilaian kualitas kode lebih mudah.

```text
lib/
├── main.dart
├── app/
│   ├── routes/          # daftar rute GetX
│   └── bindings/        # pemasangan controller
├── data/
│   ├── models/          # barang, kategori, transaksi, pengguna
│   ├── local/           # helper SQLite
│   ├── remote/          # Firebase atau Supabase, REST API
│   └── repositories/    # penghubung data lokal dan cloud
├── modules/
│   ├── auth/            # controller dan halaman login, register
│   ├── barang/          # daftar, detail, tambah, ubah
│   ├── transaksi/       # stok masuk, stok keluar, riwayat
│   ├── laporan/         # halaman dan perhitungan laporan
│   └── profil/
├── services/            # kamera, notifikasi, sinkronisasi
├── widgets/             # komponen yang dipakai ulang
└── utils/               # format tanggal, validator, konstanta
test/                    # unit test dan widget test
```

# 10. Usulan Pembagian Tugas

Setiap anggota wajib memegang modul yang jelas karena akan ditanyakan saat presentasi UAS. Berikut usulan untuk kelompok beranggotakan empat orang. Bila kelompok hanya tiga orang, tugas anggota 4 dibagi ke tiga anggota lainnya.

| **Anggota** | **Modul**                    | **Tanggung jawab**                                                                         |
|-------------|------------------------------|--------------------------------------------------------------------------------------------|
| Anggota 1   | Autentikasi dan cloud        | Login, register, sesi, pengaturan Firebase atau Supabase, sinkronisasi data, dan REST API. |
| Anggota 2   | Data barang dan kamera       | CRUD barang di SQLite, kategori, foto dengan kamera, serta unggah foto ke cloud.           |
| Anggota 3   | Transaksi dan notifikasi     | Stok masuk, stok keluar, validasi stok, riwayat transaksi, dan notifikasi stok menipis.    |
|             | Laporan, UI, dan dokumentasi | Halaman beranda dan laporan, tema tampilan, testing, build APK, dan dokumentasi.           |

# 11. Rencana Pengerjaan Mengikuti Milestone

| **Pertemuan** | **Pengerjaan di InventoryPro**                                         | **Hasil**                   |
|---------------|------------------------------------------------------------------------|-----------------------------|
| 10            | Menentukan fitur, membuat wireframe, menyusun struktur navigasi GetX.  | Proposal satu halaman       |
| 11            | Memasang login dan register.                                           | Modul autentikasi berfungsi |
| 12            | Menambahkan kamera untuk foto barang.                                  | Fitur device berfungsi      |
| 13            | Membuat tabel SQLite dan CRUD barang serta transaksi stok.             | CRUD lokal berfungsi        |
| 14            | Menyambungkan data dan foto ke Firebase atau Supabase, serta REST API. | Data cloud berfungsi        |
| 15            | Menambah notifikasi dan laporan, testing, memperbaiki bug, build APK.  | APK siap demo               |
| UAS           | Presentasi dan demo, tiap anggota menjelaskan modulnya.                | Nilai proyek akhir          |

Urutan fitur di atas mengikuti materi yang diajarkan tiap pertemuan, jadi praktikum mingguan langsung menjadi bagian aplikasi. Fitur notifikasi dan laporan paling bergantung pada data transaksi, sehingga sebaiknya dikerjakan setelah CRUD lokal selesai.

# 12. Rencana Pengujian

Pengujian dibuat sederhana tetapi mencakup bagian yang paling rawan salah. Unit test dipakai untuk logika stok, yaitu stok bertambah setelah transaksi masuk, stok berkurang setelah transaksi keluar, transaksi keluar ditolak bila melebihi stok, dan perhitungan total laporan. Widget test dipakai untuk form login, misalnya email kosong atau kata sandi terlalu pendek. Pengujian manual dilakukan di ponsel asli untuk kamera, notifikasi, dan mode offline, karena tiga hal ini sulit diuji lewat emulator. Hasil pengujian dicatat di dokumentasi bersama langkah menjalankan aplikasi dan pembagian tugas anggota.
