# Dokumentasi Checkpoint T12PP – Multimedia & Device Features

## 1. Nama Proyek
**InventoryPro – Manajemen Stok Barang**

## 2. Tujuan Implementasi Multimedia & Device Features
Melengkapi fitur perangkat pada aplikasi InventoryPro agar pengguna dapat:
- Mengambil foto kondisi barang secara langsung melalui kamera maupun memilih foto dari galeri dengan preview, penggantian, penghapusan, validasi format/ukuran, serta penyimpanan lokal & unggah ke Supabase Storage.
- Memeriksa dan meminta izin perangkat (kamera, foto/galeri sesuai platform, dan lokasi) secara aman tanpa crash apabila izin ditolak atau ditolak permanen.
- Mengambil koordinat GPS perangkat (`latitude`, `longitude`) secara real-time untuk mencatat titik lokasi penyimpanan barang, terpisah dari field manual lokasi rak (`rack_location`).
- Mengonversi koordinat GPS menjadi informasi alamat terstruktur menggunakan Reverse Geocoding (jalan, kelurahan/desa, kecamatan, kota/kabupaten, provinsi, kode pos, dan negara) serta meninjau lokasi pada peta (OpenStreetMap / Google Maps).

## 3. Package yang Digunakan
Seluruh package berikut terdaftar di `pubspec.yaml` dan telah diverifikasi melalui `flutter pub get`:
- `permission_handler: ^13.1.1` — Pengecekan dan permintaan izin runtime kamera, lokasi, dan galeri/foto.
- `image_picker: ^1.2.4` — Pengambilan gambar melalui kamera perangkat dan pemilihan gambar melalui galeri / Android System Photo Picker.
- `geolocator: ^14.0.1` — Pemeriksaan status layanan GPS, permintaan izin lokasi, pengambilan koordinat `latitude` & `longitude` akurasi tinggi, serta membuka pengaturan lokasi perangkat.
- `geocoding: ^5.1.0` — Konversi koordinat GPS menjadi alamat (`Placemark`) di platform native (Android/iOS), dilengkapi fallback HTTP OpenStreetMap Nominatim via `dio: ^5.11.1` untuk platform Web/Desktop atau saat geocoder native kosong.
- Package pendukung lain yang sudah tersedia: `url_launcher: ^6.3.3` (tautan peta), `sqflite: ^2.4.6` (penyimpanan SQLite offline-first), `supabase_flutter: ^2.18.3` (database & Storage), `get: ^4.7.3` (state management & routing).

## 4. Implementasi Kamera
- Service: `lib/data/services/image_picker_service.dart` (`ImagePickerService.pickAndValidateImage(ImageSource.camera)`).
- Mengintegrasikan `PermissionService.ensureCameraPermission()` sebelum memanggil `ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85, maxWidth: 1280)`.
- Validasi gambar: ukuran maksimal 5 MB (`maxFileSizeBytes = 5 * 1024 * 1024`) serta validasi header byte & ekstensi untuk format `jpg`, `jpeg`, `png`, dan `webp`.
- UI pada `lib/modules/items/views/item_form_page.dart`: tombol **Kamera**, preview foto via `ItemImageBox`, tombol **Ganti Foto**, **Batalkan Pilihan** (pada mode edit), dan **Hapus Foto**, serta guard anti-double-tap `_isPickingImage`.
- Penyimpanan & tampilan ulang: disimpan lokal via `LocalImageStorage` (`synced = 0`) dan disinkronkan ke Supabase Storage bucket `item-images` (`ItemRepository`), serta ditampilkan kembali pada `ItemListPage`, `ItemFormPage` (edit mode), `ItemDetailPage`, dan `DashboardPage`.

## 5. Implementasi Galeri
- Service: `lib/data/services/image_picker_service.dart` (`ImagePickerService.pickAndValidateImage(ImageSource.gallery)`).
- Pada Android, `FlutterPermissionDriver` di `lib/data/services/permission_service.dart` memanfaatkan mekanisme **Android System Photo Picker** bawaan `image_picker` tanpa memaksa prompt izin penyimpanan luas (`READ_MEDIA_IMAGES`), sementara iOS tetap melalui `Permission.photos`.
- Pembatalan pemilihan (`picked == null`) ditangani dengan mengembalikan `null` secara aman tanpa error atau mengubah data foto yang ada.

## 6. Implementasi Permission Handling
- Service: `lib/data/services/permission_service.dart` (`PermissionService` & `FlutterPermissionDriver`).
- Konfigurasi manifest Android (`android/app/src/main/AndroidManifest.xml`):
  - `CAMERA`
  - `READ_EXTERNAL_STORAGE` (`maxSdkVersion="32"`) & `READ_MEDIA_IMAGES`
  - `ACCESS_FINE_LOCATION` & `ACCESS_COARSE_LOCATION` (tanpa background location)
  - `<queries>` untuk `IMAGE_CAPTURE` dan `ACTION_VIEW` (`https`)
- Alur `ensurePermission`:
  1. Cek status izin melalui `checkStatus(type)`.
  2. Jika sudah diizinkan (`isGranted`, `isLimited`, `isProvisional`), langsung lanjutkan fitur.
  3. Jika ditolak sementara, tampilkan dialog penjelasan (rationale dialog) dengan opsi **Nanti Saja** / **Lanjutkan** sebelum memunculkan prompt sistem.
  4. Jika ditolak permanen (`isPermanentlyDenied` / `isRestricted`), tampilkan dialog informatif dengan tombol **Buka Pengaturan** (`openAppSettings()`).
  5. Penolakan izin tidak menyebabkan aplikasi crash; pengguna tetap dapat mengisi dan menyimpan data barang tanpa foto atau tanpa koordinat GPS.

## 7. Implementasi GPS
- Service: `lib/data/services/location_service.dart` (`LocationService` & `FlutterLocationDriver`).
- Alur `getCurrentLocationWithAddress`:
  1. Memeriksa status layanan lokasi/GPS (`isLocationServiceEnabled()`). Jika mati, melempar `LocationFetchException(LocationErrorCode.serviceDisabled)` dan `ItemController` menampilkan dialog **GPS Tidak Aktif** dengan tombol **Buka Pengaturan GPS** (`openLocationSettings()`).
  2. Memeriksa izin lokasi melalui `PermissionService` dan `Geolocator.checkPermission()` / `requestPermission()`.
  3. Mengambil koordinat akurasi tinggi (`LocationAccuracy.high`, timeout 20 detik).
- Integrasi di `ItemFormPage`: tombol **Ambil Lokasi Sekarang**, indikator loading (`Mengambil koordinat GPS & mengonversi alamat...`), tombol **Ambil Ulang Lokasi**, tombol **Lihat Lokasi pada Peta** (OpenStreetMap & Google Maps), tombol opsional **Salin ke Lokasi Rak** (dengan dialog konfirmasi bila `rack_location` sudah terisi manual), serta **Hapus Lokasi**.
- Pemisahan data: `rack_location` (manual) tetap terpisah dari `latitude`, `longitude`, dan kolom alamat GPS.

## 8. Implementasi Reverse Geocoding
- Dilakukan di `LocationService.reverseGeocodeCoordinates(latitude, longitude)` dengan hasil `LocationAddressResult`.
- Komponen alamat yang diekstrak bila tersedia:
  - Nama jalan (`street` / `thoroughfare` + `subThoroughfare`)
  - Kelurahan/Desa (`subLocality`)
  - Kecamatan (`locality`)
  - Kota/Kabupaten (`subAdministrativeArea`)
  - Provinsi (`administrativeArea`)
  - Negara (`country`)
  - Kode Pos (`postalCode`)
  - `latitude` dan `longitude`
- Penanganan kondisi gagal/tidak lengkap:
  - Jika reverse geocoding gagal (misalnya offline) atau hasil placemark kosong/tidak memiliki komponen alamat, koordinat GPS tetap dipertahankan bersama pesan `geocodingWarning` dan tombol **Coba Lagi** (`retryReverseGeocoding`), tanpa mengarang alamat palsu.

## 9. File yang Dibuat dan Dimodifikasi
Berikut file terkait implementasi Multimedia & Device Features serta finalisasi T12PP:
- Dimodifikasi pada finalisasi T12PP:
  - `android/app/src/main/AndroidManifest.xml` (menambahkan intent query `https` untuk membuka peta dari `url_launcher`)
  - `lib/data/services/permission_service.dart` (dukungan Android System Photo Picker pada `FlutterPermissionDriver` untuk `AppPermissionType.gallery`)
  - `lib/data/services/location_service.dart` (penambahan field `country` / Negara pada `LocationAddressResult`, penanganan hasil alamat kosong/tidak lengkap)
  - `lib/modules/items/views/item_form_page.dart` (menampilkan baris `Negara` bila tersedia dan guard anti-double-tap `_isPickingImage` pada pemilihan foto)
  - `supabase/migration_add_item_location.sql` (menyelaraskan kolom `location_postal_code`)
  - `test/permission_media_location_test.dart` (penambahan verifikasi `country` / Negara dan placemark kosong)
- Dibuat baru:
  - `T12PP_PROGRESS.md` (dokumentasi checkpoint T12PP)
- Komponen terkait yang sudah ada sebelumnya dan tetap dipertahankan:
  - `pubspec.yaml`
  - `lib/data/services/image_picker_service.dart`
  - `lib/data/models/item_model.dart`
  - `lib/data/local/database_helper.dart`
  - `lib/data/repositories/item_repository.dart`
  - `lib/modules/items/controllers/item_controller.dart`
  - `lib/modules/items/views/item_detail_page.dart`
  - `lib/widgets/item_image_box.dart`
  - `supabase/schema_items_categories.sql`

## 10. Hasil Pengujian
Pengujian otomatis dijalankan setelah perubahan terakhir menggunakan mock/fake driver dan in-memory/FFI SQLite:
- `flutter pub get`: berhasil menyelesaikan seluruh dependensi (`Got dependencies!`).
- `flutter analyze`: `No issues found! (ran in 6.5s)`.
- `flutter test`: **37/37 pengujian lulus (`+37: All tests passed!`)**, mencakup:
  - `test/permission_media_location_test.dart` (7 pengujian unit & widget integration: `PermissionService` kamera/ditolak/ditolak permanen, `ImagePickerService` kamera/galeri/batal/error, `LocationService` GPS mati/izin ditolak/koordinat/geocoding Indonesia termasuk Negara & fallback offline, migrasi SQLite v1 -> v3 dengan pelestarian data lama, serta integrasi `ItemFormPage` untuk loading GPS, alamat geocoding, peta, `Hapus Lokasi`, dan dialog izin kamera).
  - `test/auth_and_profile_test.dart`, `test/low_stock_notification_test.dart`, `test/report_logic_test.dart`, `test/luxury_toast_test.dart`, dan `test/widget_test.dart` (regression test fitur autentikasi, dashboard, CRUD barang, foto barang, transaksi stok IN/OUT, riwayat transaksi, notifikasi stok menipis, profil & sinkronisasi).

## 11. Kendala yang Ditemukan
- Pengujian unit/widget otomatis tidak menguji hardware asli (sensor kamera fisik, satelit/chip GPS fisik, serta prompt izin OS asli) maupun jaringan live ke Supabase Storage pada perangkat Android fisik, sehingga memerlukan driver mock (`_FakePermissionDriver`, `_FakeImagePicker`, `_FakeLocationDriver`).
- Saat menyesuaikan `ItemFormPage._pickImage`, memanggil `setState` untuk menonaktifkan tombol sebelum transisi ripple/dialog selesai sempat memicu `pumpAndSettle timed out` pada widget test dialog izin; kendala ini diselesaikan dengan menjaga `_isPickingImage` sebagai lock sinkron/asinkron tanpa memicu `setState` di tengah pembukaan dialog.

## 12. Fitur yang Masih Memerlukan Pengujian Manual
Pengujian berikut perlu dilakukan langsung oleh pengembang/penguji pada perangkat Android fisik dan/atau Flutter Web dengan koneksi internet & proyek Supabase aktif:
1. **Kamera Fisik (Android)**: menekan tombol **Kamera**, mengambil foto nyata, melihat preview, mengganti/menghapus foto, menyimpan barang, menutup paksa aplikasi lalu membuka ulang untuk memastikan foto tetap tampil dari lokal & Supabase Storage.
2. **Galeri / Photo Picker (Android & Web)**: memilih foto nyata dari galeri perangkat dan membatalkan pemilihan foto.
3. **Runtime Permission OS (Android)**: menguji skenario izin Kamera & Lokasi saat diberikan, ditolak, dan ditolak permanen (*Don't ask again*) hingga tombol **Buka Pengaturan** mengarah ke App Info OS.
4. **GPS Real-Time & Reverse Geocoding Live**: menguji tombol **Ambil Lokasi Sekarang** di luar/dalam ruangan dengan GPS aktif maupun GPS dimatikan, memverifikasi hasil koordinat & komponen alamat nyata (`Jalan`, `Kelurahan/Desa`, `Kecamatan`, `Kota/Kabupaten`, `Provinsi`, `Negara`, `Kode Pos`), menguji saat koneksi internet dimatikan (fallback peringatan), serta menekan **Lihat Lokasi pada Peta** (OpenStreetMap / Google Maps).
5. **Sinkronisasi Supabase End-to-End**: menjalankan `supabase/migration_add_item_location.sql` (bila tabel `items` belum memiliki seluruh kolom lokasi) lalu memverifikasi data `latitude`, `longitude`, `location_*`, dan `image_url` tersimpan di tabel `items` serta foto terunggah di bucket `item-images`.

## 13. Pembagian Tugas Anggota Kelompok
*(Catatan: informasi nama anggota kelompok tidak tersedia di dalam kode/repositori sehingga belum dapat diisi otomatis. Mohon konfirmasi nama anggota dan lengkapi daftar di bawah sesuai pembagian aktual kelompok Anda.)*

- **[Nama Anggota 1 — Perlu Konfirmasi]**: Integrasi Supabase Auth, Dashboard, dan Manajemen Kategori/Barang (CRUD).
- **[Nama Anggota 2 — Perlu Konfirmasi]**: Implementasi Multimedia (`image_picker`, upload foto Supabase Storage, tampilan preview/detail) & `permission_handler`.
- **[Nama Anggota 3 — Perlu Konfirmasi]**: Implementasi Lokasi GPS (`geolocator`), Reverse Geocoding (`geocoding` + fallback Nominatim), migrasi SQLite/Supabase, serta pengujian fitur.
- **[Nama Anggota 4 — Perlu Konfirmasi]**: Transaksi Stok (IN/OUT), Notifikasi Stok Menipis, Laporan PDF, serta penyusunan dokumentasi checkpoint.
