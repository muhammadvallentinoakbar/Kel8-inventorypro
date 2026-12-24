import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:inventory_pro/app/routes/app_pages.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/data/local/database_helper.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/services/image_picker_service.dart';
import 'package:inventory_pro/data/services/location_service.dart';
import 'package:inventory_pro/data/services/permission_service.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';

class _FakePermissionDriver implements PermissionDriver {
  final Map<AppPermissionType, PermissionStatus> statuses = {
    AppPermissionType.camera: PermissionStatus.denied,
    AppPermissionType.gallery: PermissionStatus.denied,
    AppPermissionType.locationWhenInUse: PermissionStatus.denied,
  };

  final Map<AppPermissionType, PermissionStatus> requestResults = {
    AppPermissionType.camera: PermissionStatus.granted,
    AppPermissionType.gallery: PermissionStatus.granted,
    AppPermissionType.locationWhenInUse: PermissionStatus.granted,
  };

  int checkCalls = 0;
  int requestCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<PermissionStatus> checkStatus(AppPermissionType type) async {
    checkCalls++;
    return statuses[type] ?? PermissionStatus.denied;
  }

  @override
  Future<PermissionStatus> request(AppPermissionType type) async {
    requestCalls++;
    final next = requestResults[type] ?? PermissionStatus.denied;
    statuses[type] = next;
    return next;
  }

  @override
  Future<bool> openAppSettings() async {
    openSettingsCalls++;
    return true;
  }
}

class _FakeImagePicker extends ImagePicker {
  ImageSource? lastSource;
  XFile? nextFile;
  Object? nextError;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastSource = source;
    if (nextError != null) {
      throw nextError!;
    }
    return nextFile;
  }
}

class _FakeLocationDriver implements LocationDriver {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestPermissionResult = LocationPermission.whileInUse;
  Position? position;
  Object? positionError;
  List<Placemark> placemarks = const [];
  Object? geocodingError;
  Completer<Position>? positionCompleter;
  int openLocationSettingsCalls = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    permission = requestPermissionResult;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition() async {
    if (positionCompleter != null) {
      return positionCompleter!.future;
    }
    if (positionError != null) {
      throw positionError!;
    }
    return position ??
        Position(
          longitude: 106.827153,
          latitude: -6.175392,
          timestamp: DateTime(2026, 12, 17, 9, 0),
          accuracy: 5,
          altitude: 10,
          altitudeAccuracy: 1,
          heading: 0,
          headingAccuracy: 1,
          speed: 0,
          speedAccuracy: 0,
        );
  }

  @override
  Future<List<Placemark>> placemarkFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    if (geocodingError != null) {
      throw geocodingError!;
    }
    return placemarks;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

class _FakeItemRepository extends ItemRepository {
  _FakeItemRepository(this._store);

  final List<ItemModel> _store;
  ItemModel? lastSaved;

  @override
  Future<List<ItemModel>> fetchItems({String? userId}) async =>
      List<ItemModel>.from(_store);

  @override
  Future<ItemModel> saveItemLocal({
    ItemModel? editingItem,
    required String name,
    required String sku,
    String? categoryId,
    String? categoryName,
    required String unit,
    required int stock,
    required int minStock,
    String? rackLocation,
    double? latitude,
    double? longitude,
    String? locationAddress,
    String? locationStreet,
    String? locationVillage,
    String? locationDistrict,
    String? locationCity,
    String? locationProvince,
    String? locationPostalCode,
    bool clearLocation = false,
    Uint8List? imageBytes,
    String? imageFileName,
    bool removeExistingImage = false,
    String? userId,
  }) async {
    final updated = (editingItem ??
            ItemModel(
              id: 'item-loc-1',
              userId: userId ?? 'user-1',
              name: name,
              sku: sku,
              unit: unit,
              stock: stock,
              minStock: minStock,
            ))
        .copyWith(
          name: name.trim(),
          sku: sku.trim(),
          unit: unit.trim(),
          minStock: minStock,
          rackLocation: rackLocation?.trim(),
          latitude: latitude,
          longitude: longitude,
          locationAddress: locationAddress?.trim(),
          locationStreet: locationStreet?.trim(),
          locationVillage: locationVillage?.trim(),
          locationDistrict: locationDistrict?.trim(),
          locationCity: locationCity?.trim(),
          locationProvince: locationProvince?.trim(),
          locationPostalCode: locationPostalCode?.trim(),
          clearLocation: clearLocation,
          synced: true,
        );
    lastSaved = updated;
    final idx = _store.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _store[idx] = updated;
    } else {
      _store.insert(0, updated);
    }
    return updated;
  }
}

void main() {
  sqfliteFfiInit();

  // Valid 1x1 transparent PNG bytes for Image.memory decoding in widget tests
  final validPngBytes = Uint8List.fromList(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ]);

  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('PermissionService & Media Tests', () {
    test(
      'shows rationale before requesting camera permission and handles denied & permanentlyDenied',
      () async {
        final driver = _FakePermissionDriver();
        var rationaleShown = 0;
        var settingsShown = 0;
        final notifications = <String>[];

        // 1. Denied after rationale
        driver.statuses[AppPermissionType.camera] = PermissionStatus.denied;
        driver.requestResults[AppPermissionType.camera] =
            PermissionStatus.denied;

        final service = PermissionService(
          driver: driver,
          onShowRationaleDialog: (_, _) async {
            rationaleShown++;
            return true;
          },
          onShowOpenSettingsDialog: (_, _) async {
            settingsShown++;
            return true;
          },
          onNotify: (title, msg, _) => notifications.add('$title: $msg'),
        );

        final deniedResult = await service.ensureCameraPermission();
        expect(deniedResult, isFalse);
        expect(rationaleShown, 1);
        expect(driver.requestCalls, 1);
        expect(notifications.last, contains('Izin Ditolak'));

        // 2. Permanently denied -> opens app settings dialog without crashing
        driver.statuses[AppPermissionType.camera] =
            PermissionStatus.permanentlyDenied;
        final permDeniedResult = await service.ensureCameraPermission();
        expect(permDeniedResult, isFalse);
        expect(settingsShown, 1);
        expect(driver.openSettingsCalls, 1);

        // 3. Already granted -> returns true immediately without rationale
        driver.statuses[AppPermissionType.camera] = PermissionStatus.granted;
        final grantedResult = await service.ensureCameraPermission();
        expect(grantedResult, isTrue);
        expect(rationaleShown, 1);
      },
    );

    test(
      'ImagePickerService picks camera and gallery photos, handles cancellation and failures',
      () async {
        final driver = _FakePermissionDriver()
          ..statuses[AppPermissionType.camera] = PermissionStatus.granted
          ..statuses[AppPermissionType.gallery] = PermissionStatus.granted;
        final permissionService = PermissionService(
          driver: driver,
          onShowRationaleDialog: (_, _) async => true,
        );
        final fakePicker = _FakeImagePicker();
        final pickerService = ImagePickerService(
          picker: fakePicker,
          permissionService: permissionService,
        );

        // 1. Camera capture succeeds
        fakePicker.nextFile = XFile.fromData(
          validPngBytes,
          name: 'kamera_barang.png',
        );
        final cameraRes = await pickerService.pickAndValidateImage(
          ImageSource.camera,
        );
        expect(fakePicker.lastSource, ImageSource.camera);
        expect(cameraRes, isNotNull);
        expect(cameraRes!.mimeType, 'image/png');

        // 2. Gallery pick succeeds
        fakePicker.nextFile = XFile.fromData(
          validPngBytes,
          name: 'galeri_barang.png',
        );
        final galleryRes = await pickerService.pickAndValidateImage(
          ImageSource.gallery,
        );
        expect(fakePicker.lastSource, ImageSource.gallery);
        expect(galleryRes, isNotNull);

        // 3. User cancels picker -> returns null cleanly
        fakePicker.nextFile = null;
        final cancelledRes = await pickerService.pickAndValidateImage(
          ImageSource.gallery,
        );
        expect(cancelledRes, isNull);

        // 4. Camera denied -> does not open picker and returns null cleanly
        driver.statuses[AppPermissionType.camera] = PermissionStatus.denied;
        driver.requestResults[AppPermissionType.camera] =
            PermissionStatus.denied;
        final blockedRes = await pickerService.pickAndValidateImage(
          ImageSource.camera,
        );
        expect(blockedRes, isNull);

        // 5. Hardware/platform failure -> throws ImageSelectionException
        driver.statuses[AppPermissionType.camera] = PermissionStatus.granted;
        fakePicker.nextError = PlatformException(
          code: 'no_available_camera',
          message: 'Camera missing',
        );
        await expectLater(
          pickerService.pickAndValidateImage(ImageSource.camera),
          throwsA(isA<ImageSelectionException>()),
        );
      },
    );
  });

  group('LocationService (Geolocator + Geocoding) Tests', () {
    test(
      'handles GPS disabled, permission denied, coordinates fetch, and Indonesian geocoding',
      () async {
        final permDriver = _FakePermissionDriver()
          ..statuses[AppPermissionType.locationWhenInUse] =
              PermissionStatus.granted;
        final permissionService = PermissionService(
          driver: permDriver,
          onShowRationaleDialog: (_, _) async => true,
        );
        final locationDriver = _FakeLocationDriver();
        final locationService = LocationService(
          driver: locationDriver,
          permissionService: permissionService,
        );

        // 1. GPS disabled
        locationDriver.serviceEnabled = false;
        await expectLater(
          locationService.getCurrentLocationWithAddress(),
          throwsA(
            isA<LocationFetchException>().having(
              (e) => e.code,
              'code',
              LocationErrorCode.serviceDisabled,
            ),
          ),
        );

        // 2. Permission denied
        locationDriver.serviceEnabled = true;
        permDriver.statuses[AppPermissionType.locationWhenInUse] =
            PermissionStatus.denied;
        permDriver.requestResults[AppPermissionType.locationWhenInUse] =
            PermissionStatus.denied;
        await expectLater(
          locationService.getCurrentLocationWithAddress(),
          throwsA(
            isA<LocationFetchException>().having(
              (e) => e.code,
              'code',
              LocationErrorCode.permissionDenied,
            ),
          ),
        );

        // 3. Success coordinates + full geocoding address (including postal code & country)
        permDriver.statuses[AppPermissionType.locationWhenInUse] =
            PermissionStatus.granted;
        locationDriver.placemarks = const [
          Placemark(
            street: 'Jl. Merdeka No. 10',
            subLocality: 'Gambir',
            locality: 'Gambir',
            subAdministrativeArea: 'Jakarta Pusat',
            administrativeArea: 'DKI Jakarta',
            country: 'Indonesia',
            postalCode: '10110',
          ),
        ];

        final result = await locationService.getCurrentLocationWithAddress();
        expect(result.latitude, closeTo(-6.175392, 0.0001));
        expect(result.longitude, closeTo(106.827153, 0.0001));
        expect(result.street, 'Jl. Merdeka No. 10');
        expect(result.village, 'Gambir');
        expect(result.district, 'Gambir');
        expect(result.city, 'Jakarta Pusat');
        expect(result.province, 'DKI Jakarta');
        expect(result.country, 'Indonesia');
        expect(result.postalCode, '10110');
        expect(result.geocodingWarning, isNull);
        expect(
          result.formattedAddress,
          'Jl. Merdeka No. 10, Gambir, Jakarta Pusat, DKI Jakarta, 10110, Indonesia',
        );

        // 4. Empty/incomplete placemark returns coordinates with clear warning
        locationDriver.placemarks = const [Placemark()];
        final emptyAddressResult = await locationService
            .getCurrentLocationWithAddress();
        expect(emptyAddressResult.latitude, closeTo(-6.175392, 0.0001));
        expect(emptyAddressResult.longitude, closeTo(106.827153, 0.0001));
        expect(emptyAddressResult.hasAddressDetails, isFalse);
        expect(emptyAddressResult.geocodingWarning, isNotNull);

        // 4. Nominatim Web/Fallback parser handles Indonesian address & postal code
        final nominatimPlace = FlutterLocationDriver.parseNominatimResponse({
          'display_name':
              'Jl. Jenderal Sudirman No. 52, Senayan, Kebayoran Baru, Jakarta Selatan, DKI Jakarta, 12190, Indonesia',
          'address': {
            'road': 'Jl. Jenderal Sudirman',
            'house_number': '52',
            'village': 'Senayan',
            'city_district': 'Kebayoran Baru',
            'city': 'Jakarta Selatan',
            'state': 'DKI Jakarta',
            'postcode': '12190',
          },
        });
        expect(nominatimPlace, isNotNull);
        expect(nominatimPlace!.street, 'Jl. Jenderal Sudirman No. 52');
        expect(nominatimPlace.subLocality, 'Senayan');
        expect(nominatimPlace.locality, 'Kebayoran Baru');
        expect(nominatimPlace.subAdministrativeArea, 'Jakarta Selatan');
        expect(nominatimPlace.administrativeArea, 'DKI Jakarta');
        expect(nominatimPlace.postalCode, '12190');

        // 5. Geocoding failure fallback preserves GPS coordinates
        locationDriver.geocodingError = Exception('Offline geocoder');
        final offlineResult = await locationService
            .getCurrentLocationWithAddress();
        expect(offlineResult.latitude, closeTo(-6.175392, 0.0001));
        expect(offlineResult.longitude, closeTo(106.827153, 0.0001));
        expect(offlineResult.geocodingWarning, isNotNull);

        // 6. Browser unsupported Geolocation API throws structured error
        locationDriver.positionError = UnsupportedError(
          'Geolocation API is not supported',
        );
        await expectLater(
          locationService.getCurrentLocationWithAddress(),
          throwsA(
            isA<LocationFetchException>().having(
              (e) => e.code,
              'code',
              LocationErrorCode.unsupported,
            ),
          ),
        );
      },
    );
  });

  group('SQLite Migration v1 -> v2 Compatibility', () {
    test('upgrades existing v1 database without losing items and saves GPS fields', () async {
      final tempDir = Directory.systemTemp.createTempSync('invpro_mig_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbPath = p.join(tempDir.path, 'legacy_v1.db');

      // Create v1 schema manually without location columns & insert existing item
      final legacyDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE categories (
                id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                name TEXT NOT NULL,
                description TEXT,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                is_deleted INTEGER NOT NULL DEFAULT 0,
                synced INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE items (
                id TEXT PRIMARY KEY,
                user_id TEXT NOT NULL,
                category_id TEXT,
                category_name TEXT,
                name TEXT NOT NULL,
                sku TEXT NOT NULL,
                unit TEXT NOT NULL,
                stock INTEGER NOT NULL DEFAULT 0,
                min_stock INTEGER NOT NULL DEFAULT 0,
                rack_location TEXT,
                image_url TEXT,
                local_image_path TEXT,
                pending_image_delete INTEGER NOT NULL DEFAULT 0,
                is_active INTEGER NOT NULL DEFAULT 1,
                has_transactions INTEGER NOT NULL DEFAULT 0,
                is_deleted INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                synced INTEGER NOT NULL DEFAULT 0,
                sync_error TEXT
              )
            ''');
          },
        ),
      );

      await legacyDb.insert('items', {
        'id': 'legacy-item-1',
        'user_id': 'user-1',
        'name': 'Rak Besi Lama',
        'sku': 'RAK-001',
        'unit': 'unit',
        'stock': 12,
        'min_stock': 3,
        'rack_location': 'Gudang A',
        'is_active': 1,
        'has_transactions': 0,
        'is_deleted': 0,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'synced': 1,
      });
      await legacyDb.close();

      // Open with DatabaseHelper (version 2)
      final helper = DatabaseHelper(
        dbName: dbPath,
        databaseFactory: databaseFactoryFfi,
      );
      await helper.initialize();
      addTearDown(() async => helper.close());

      final legacyItem = await helper.getItemById('legacy-item-1');
      expect(legacyItem, isNotNull);
      expect(legacyItem!.name, 'Rak Besi Lama');
      expect(legacyItem.rackLocation, 'Gudang A');
      expect(legacyItem.latitude, isNull);

      // Update with GPS coordinates & address
      await helper.upsertItem(
        legacyItem.copyWith(
          latitude: -6.200000,
          longitude: 106.816666,
          locationAddress: 'Jl. Sudirman No. 1, Tanah Abang, Jakarta Pusat, DKI Jakarta',
          locationStreet: 'Jl. Sudirman No. 1',
          locationVillage: 'Bendungan Hilir',
          locationDistrict: 'Tanah Abang',
          locationCity: 'Jakarta Pusat',
          locationProvince: 'DKI Jakarta',
        ),
      );

      final updated = await helper.getItemById('legacy-item-1');
      expect(updated?.latitude, closeTo(-6.2, 0.0001));
      expect(updated?.longitude, closeTo(106.816666, 0.0001));
      expect(updated?.locationStreet, 'Jl. Sudirman No. 1');
      expect(updated?.locationProvince, 'DKI Jakarta');
    });
  });

  group('ItemFormPage Widget Integration (Camera, Gallery, GPS & Geocoding)', () {
    testWidgets(
      'displays loading indicator, geocoded address fields, preserves manual location unless confirmed, and supports update/clear',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final permDriver = _FakePermissionDriver()
          ..statuses[AppPermissionType.camera] = PermissionStatus.granted
          ..statuses[AppPermissionType.gallery] = PermissionStatus.granted
          ..statuses[AppPermissionType.locationWhenInUse] =
              PermissionStatus.granted;
        final permissionService = PermissionService(driver: permDriver);

        final fakePicker = _FakeImagePicker()
          ..nextFile = XFile.fromData(validPngBytes, name: 'foto_barang.png');
        final imageService = ImagePickerService(
          picker: fakePicker,
          permissionService: permissionService,
        );

        final locDriver = _FakeLocationDriver()
          ..placemarks = const [
            Placemark(
              street: 'Jl. Asia Afrika No. 8',
              subLocality: 'Braga',
              locality: 'Sumur Bandung',
              subAdministrativeArea: 'Kota Bandung',
              administrativeArea: 'Jawa Barat',
              country: 'Indonesia',
              postalCode: '40111',
            ),
          ];
        final locCompleter = Completer<Position>();
        locDriver.positionCompleter = locCompleter;

        final locationService = LocationService(
          driver: locDriver,
          permissionService: permissionService,
        );

        Get.put<SupabaseService>(SupabaseService(), permanent: true);
        final fakeRepo = _FakeItemRepository([]);
        Get.put<PermissionService>(permissionService, permanent: true);
        Get.put<ImagePickerService>(imageService, permanent: true);
        Get.put<LocationService>(locationService, permanent: true);
        Get.put<ItemRepository>(fakeRepo, permanent: true);
        Get.put<ItemController>(
          ItemController(
            repository: fakeRepo,
            imagePickerService: imageService,
            locationService: locationService,
          ),
          permanent: true,
        );

        await tester.pumpWidget(
          GetMaterialApp(initialRoute: Routes.itemForm, getPages: AppPages.pages),
        );
        await tester.pumpAndSettle();

        // Enter manual rack location
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Lokasi Rak / Penyimpanan'),
          'Rak Manual B-04',
        );

        // Pick photo from Kamera -> preview & Ganti Foto / Hapus Foto controls appear
        await tester.tap(find.text('Kamera'));
        await tester.pumpAndSettle();
        expect(find.text('Ganti Foto'), findsOneWidget);
        expect(find.text('Hapus Foto'), findsOneWidget);

        // Tap Ambil Lokasi Sekarang -> loading indicator appears
        await tester.ensureVisible(find.text('Ambil Lokasi Sekarang'));
        await tester.tap(find.text('Ambil Lokasi Sekarang'));
        await tester.pump();

        expect(
          find.text('Mengambil koordinat GPS & mengonversi alamat...'),
          findsOneWidget,
        );

        // Complete GPS fetch
        locCompleter.complete(
          Position(
            longitude: 107.609810,
            latitude: -6.921857,
            timestamp: DateTime(2026, 12, 17),
            accuracy: 5,
            altitude: 0,
            altitudeAccuracy: 1,
            heading: 0,
            headingAccuracy: 1,
            speed: 0,
            speedAccuracy: 0,
          ),
        );
        await tester.pumpAndSettle();

        // Verify GPS + Geocoding details displayed
        expect(find.text('Lokasi GPS Berhasil Ditemukan'), findsOneWidget);
        expect(find.text('-6.921857'), findsOneWidget);
        expect(find.text('107.609810'), findsOneWidget);
        expect(find.text('Jl. Asia Afrika No. 8'), findsOneWidget);
        expect(find.text('Braga'), findsOneWidget);
        expect(find.text('Sumur Bandung'), findsOneWidget);
        expect(find.text('Kota Bandung'), findsOneWidget);
        expect(find.text('Jawa Barat'), findsOneWidget);
        expect(find.text('Indonesia'), findsOneWidget);
        expect(find.text('40111'), findsOneWidget);
        expect(find.text('Ambil Ulang Lokasi'), findsOneWidget);
        expect(find.text('Lihat Lokasi pada Peta'), findsOneWidget);
        expect(find.text('Hapus Lokasi'), findsOneWidget);

        // Manual rack location must NOT be overwritten automatically!
        expect(find.text('Rak Manual B-04'), findsOneWidget);

        // Tap Lihat Lokasi pada Peta -> map preview dialog opens & closes cleanly
        await tester.ensureVisible(find.text('Lihat Lokasi pada Peta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Lokasi pada Peta'));
        await tester.pumpAndSettle();
        expect(find.text('Buka di OpenStreetMap'), findsOneWidget);
        expect(find.text('Buka di Google Maps'), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Tapping Salin ke Lokasi Rak asks confirmation when manual value exists
        await tester.ensureVisible(find.text('Salin ke Lokasi Rak'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salin ke Lokasi Rak'));
        await tester.pumpAndSettle();
        expect(find.text('Ganti Lokasi Penyimpanan?'), findsOneWidget);

        // User chooses Pertahankan -> manual value kept
        await tester.tap(find.text('Pertahankan'));
        await tester.pumpAndSettle();
        expect(find.text('Rak Manual B-04'), findsOneWidget);

        // Fill required item fields and submit
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Barang *'),
          'Printer Barcode',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'SKU / Kode Barang *'),
          'PRT-LOC-01',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Satuan *'),
          'unit',
        );

        await tester.ensureVisible(find.text('Simpan Barang'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Simpan Barang'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastSaved, isNotNull);
        expect(fakeRepo.lastSaved!.rackLocation, 'Rak Manual B-04');
        expect(fakeRepo.lastSaved!.latitude, closeTo(-6.921857, 0.0001));
        expect(fakeRepo.lastSaved!.longitude, closeTo(107.609810, 0.0001));
        expect(fakeRepo.lastSaved!.locationProvince, 'Jawa Barat');
        expect(fakeRepo.lastSaved!.locationPostalCode, '40111');
      },
    );

    testWidgets(
      'supports Hapus Lokasi and keeps manual rack location intact',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final permDriver = _FakePermissionDriver()
          ..statuses[AppPermissionType.locationWhenInUse] =
              PermissionStatus.granted;
        final permissionService = PermissionService(driver: permDriver);
        final locDriver = _FakeLocationDriver()
          ..placemarks = const [
            Placemark(
              street: 'Jl. Diponegoro No. 22',
              subLocality: 'Citarum',
              locality: 'Bandung Wetan',
              subAdministrativeArea: 'Kota Bandung',
              administrativeArea: 'Jawa Barat',
            ),
          ];
        final locationService = LocationService(
          driver: locDriver,
          permissionService: permissionService,
        );

        Get.put<SupabaseService>(SupabaseService(), permanent: true);
        final fakeRepo = _FakeItemRepository([]);
        Get.put<PermissionService>(permissionService, permanent: true);
        Get.put<ImagePickerService>(
          ImagePickerService(permissionService: permissionService),
          permanent: true,
        );
        Get.put<LocationService>(locationService, permanent: true);
        Get.put<ItemRepository>(fakeRepo, permanent: true);
        Get.put<ItemController>(
          ItemController(
            repository: fakeRepo,
            locationService: locationService,
          ),
          permanent: true,
        );

        await tester.pumpWidget(
          GetMaterialApp(initialRoute: Routes.itemForm, getPages: AppPages.pages),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Lokasi Rak / Penyimpanan'),
          'Gudang Timur',
        );

        await tester.ensureVisible(find.text('Ambil Lokasi Sekarang'));
        await tester.tap(find.text('Ambil Lokasi Sekarang'));
        await tester.pumpAndSettle();
        expect(find.text('Jl. Diponegoro No. 22'), findsOneWidget);
        expect(find.text('Hapus Lokasi'), findsOneWidget);

        await tester.ensureVisible(find.text('Hapus Lokasi'));
        await tester.tap(find.text('Hapus Lokasi'));
        await tester.pumpAndSettle();

        expect(find.text('Jl. Diponegoro No. 22'), findsNothing);
        expect(find.text('Ambil Lokasi Sekarang'), findsOneWidget);
        expect(find.text('Gudang Timur'), findsOneWidget);
      },
    );

    testWidgets(
      'shows rationale dialog when camera permission is denied and handles denial without crashing',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final permDriver = _FakePermissionDriver()
          ..statuses[AppPermissionType.camera] = PermissionStatus.denied
          ..requestResults[AppPermissionType.camera] = PermissionStatus.denied;
        final permissionService = PermissionService(driver: permDriver);
        final imageService = ImagePickerService(
          picker: _FakeImagePicker(),
          permissionService: permissionService,
        );
        Get.put<SupabaseService>(SupabaseService(), permanent: true);
        final fakeRepo = _FakeItemRepository([]);
        Get.put<PermissionService>(permissionService, permanent: true);
        Get.put<ImagePickerService>(imageService, permanent: true);
        Get.put<LocationService>(
          LocationService(
            driver: _FakeLocationDriver(),
            permissionService: permissionService,
          ),
          permanent: true,
        );
        Get.put<ItemRepository>(fakeRepo, permanent: true);
        Get.put<ItemController>(
          ItemController(
            repository: fakeRepo,
            imagePickerService: imageService,
          ),
          permanent: true,
        );

        await tester.pumpWidget(
          GetMaterialApp(initialRoute: Routes.itemForm, getPages: AppPages.pages),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Kamera'));
        await tester.pumpAndSettle();

        // Rationale dialog is shown
        expect(find.text('Izin Kamera Diperlukan'), findsOneWidget);
        await tester.tap(find.text('Lanjutkan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Still on ItemFormPage cleanly without crash, and no photo selected
        expect(find.text('Belum ada foto'), findsOneWidget);
        expect(permDriver.requestCalls, 1);

        // Drain snackbar animation & timer
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      },
    );
  });
}
