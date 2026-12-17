import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import 'permission_service.dart';

/// Kode kesalahan terstruktur saat mengambil lokasi GPS atau alamat.
enum LocationErrorCode {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  failed,
}

/// Exception terstruktur ketika pengambilan lokasi GPS gagal.
class LocationFetchException implements Exception {
  const LocationFetchException(this.code, this.message);

  final LocationErrorCode code;
  final String message;

  @override
  String toString() => message;
}

/// Hasil koordinat GPS dan informasi alamat hasil reverse geocoding.
class LocationAddressResult {
  const LocationAddressResult({
    required this.latitude,
    required this.longitude,
    this.street,
    this.village,
    this.district,
    this.city,
    this.province,
    this.geocodingWarning,
  });

  final double latitude;
  final double longitude;

  /// Nama jalan (`street` / `thoroughfare`).
  final String? street;

  /// Kelurahan atau desa (`subLocality`).
  final String? village;

  /// Kecamatan (`locality`).
  final String? district;

  /// Kota atau kabupaten (`subAdministrativeArea`).
  final String? city;

  /// Provinsi (`administrativeArea`).
  final String? province;

  /// Pesan peringatan jika koordinat berhasil diambil tetapi reverse geocoding gagal.
  final String? geocodingWarning;

  bool get hasAddressDetails =>
      _nonEmpty(street) != null ||
      _nonEmpty(village) != null ||
      _nonEmpty(district) != null ||
      _nonEmpty(city) != null ||
      _nonEmpty(province) != null;

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get formattedAddress {
    final parts = <String>[];
    for (final raw in [street, village, district, city, province]) {
      final clean = _nonEmpty(raw);
      if (clean != null && !parts.contains(clean)) {
        parts.add(clean);
      }
    }
    return parts.join(', ');
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}

/// Abstraksi driver Geolocator & Geocoding agar dapat diuji secara unit test.
abstract class LocationDriver {
  Future<bool> isLocationServiceEnabled();

  Future<LocationPermission> checkPermission();

  Future<LocationPermission> requestPermission();

  Future<Position> getCurrentPosition();

  Future<List<Placemark>> placemarkFromCoordinates(
    double latitude,
    double longitude,
  );

  Future<bool> openLocationSettings();
}

/// Implementasi default [LocationDriver] menggunakan `geolocator` dan `geocoding`.
class FlutterLocationDriver implements LocationDriver {
  const FlutterLocationDriver();

  @override
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<LocationPermission> checkPermission() {
    return Geolocator.checkPermission();
  }

  @override
  Future<LocationPermission> requestPermission() {
    return Geolocator.requestPermission();
  }

  @override
  Future<Position> getCurrentPosition() {
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  @override
  Future<List<Placemark>> placemarkFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    if (GeocodingPlatformFactory.instance == null) {
      throw MissingPluginException(
        'Geocoding tidak tersedia pada platform ini.',
      );
    }
    final geocoder = Geocoding(locale: const Locale('id', 'ID'));
    return geocoder.placemarkFromCoordinates(latitude, longitude);
  }

  @override
  Future<bool> openLocationSettings() {
    return Geolocator.openLocationSettings();
  }
}

/// Service GetX untuk memeriksa GPS, meminta izin lokasi, mengambil koordinat
/// (latitude & longitude), serta mengonversi koordinat menjadi alamat terstruktur.
class LocationService extends GetxService {
  LocationService({
    LocationDriver? driver,
    this.permissionService,
  }) : _driver = driver ?? const FlutterLocationDriver();

  final LocationDriver _driver;
  final PermissionService? permissionService;

  static LocationService get to => Get.find<LocationService>();

  PermissionService? get _resolvedPermissionService {
    if (permissionService != null) return permissionService;
    if (Get.isRegistered<PermissionService>()) {
      return Get.find<PermissionService>();
    }
    return null;
  }

  /// Membuka pengaturan lokasi/GPS perangkat.
  Future<bool> openLocationSettings() async {
    try {
      return await _driver.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  /// Mengambil lokasi GPS perangkat saat ini sekaligus melakukan reverse geocoding.
  Future<LocationAddressResult> getCurrentLocationWithAddress({
    BuildContext? context,
  }) async {
    final serviceEnabled = await _isServiceEnabledSafely();
    if (!serviceEnabled) {
      throw const LocationFetchException(
        LocationErrorCode.serviceDisabled,
        'GPS atau layanan lokasi perangkat tidak aktif. Aktifkan GPS lalu coba lagi.',
      );
    }

    // 1. Kelola izin melalui PermissionService (dialog penjelasan & buka pengaturan).
    final permissionService = _resolvedPermissionService;
    if (permissionService != null) {
      if (context != null && !context.mounted) {
        throw const LocationFetchException(
          LocationErrorCode.permissionDenied,
          'Pengambilan lokasi dibatalkan karena halaman telah ditutup.',
        );
      }
      final allowed = await permissionService.ensureLocationPermission(
        context: context,
      );
      if (!allowed) {
        throw const LocationFetchException(
          LocationErrorCode.permissionDenied,
          'Izin lokasi belum diberikan. Aktifkan izin lokasi untuk mengambil koordinat.',
        );
      }
    }

    // 2. Pastikan izin dari sisi Geolocator juga aktif (penting untuk Web/Desktop).
    try {
      var geoPermission = await _driver.checkPermission();
      if (geoPermission == LocationPermission.denied) {
        geoPermission = await _driver.requestPermission();
      }
      if (geoPermission == LocationPermission.denied) {
        throw const LocationFetchException(
          LocationErrorCode.permissionDenied,
          'Izin lokasi ditolak oleh pengguna.',
        );
      }
      if (geoPermission == LocationPermission.deniedForever) {
        throw const LocationFetchException(
          LocationErrorCode.permissionDeniedForever,
          'Izin lokasi ditolak secara permanen. Buka Pengaturan Aplikasi untuk mengaktifkannya.',
        );
      }
    } on LocationFetchException {
      rethrow;
    } on MissingPluginException {
      // Abaikan jika implementasi platform tidak menyediakan checkPermission terpisah.
    } catch (e) {
      throw LocationFetchException(
        LocationErrorCode.failed,
        'Gagal memeriksa izin lokasi: $e',
      );
    }

    // 3. Ambil koordinat GPS.
    final Position position;
    try {
      position = await _driver.getCurrentPosition();
    } on TimeoutException {
      throw const LocationFetchException(
        LocationErrorCode.timeout,
        'Waktu pencarian sinyal GPS habis. Pastikan Anda berada di area dengan sinyal lokasi yang baik.',
      );
    } on LocationServiceDisabledException {
      throw const LocationFetchException(
        LocationErrorCode.serviceDisabled,
        'Layanan GPS perangkat sedang nonaktif. Silakan aktifkan GPS terlebih dahulu.',
      );
    } on PermissionDeniedException {
      throw const LocationFetchException(
        LocationErrorCode.permissionDenied,
        'Akses lokasi ditolak oleh sistem perangkat.',
      );
    } on PlatformException catch (e) {
      throw LocationFetchException(
        LocationErrorCode.failed,
        'Gagal mendapatkan koordinat GPS: ${e.message ?? e.code}',
      );
    } catch (e) {
      throw LocationFetchException(
        LocationErrorCode.failed,
        'Gagal mendapatkan koordinat GPS: $e',
      );
    }

    // 4. Konversi koordinat menjadi alamat terstruktur.
    return reverseGeocodeCoordinates(position.latitude, position.longitude);
  }

  /// Mengonversi koordinat [latitude] dan [longitude] menjadi alamat terstruktur.
  /// Jika reverse geocoding gagal (mis. offline), koordinat tetap dikembalikan
  /// bersama pesan peringatan non-fatal pada [LocationAddressResult.geocodingWarning].
  Future<LocationAddressResult> reverseGeocodeCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await _driver.placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isEmpty) {
        return LocationAddressResult(
          latitude: latitude,
          longitude: longitude,
          geocodingWarning:
              'Koordinat berhasil diambil, tetapi detail alamat tidak ditemukan.',
        );
      }

      final place = placemarks.first;
      final street = _resolveStreet(place);
      final village = _clean(place.subLocality);
      final district = _clean(place.locality);
      final city = _clean(place.subAdministrativeArea);
      final province = _clean(place.administrativeArea);

      return LocationAddressResult(
        latitude: latitude,
        longitude: longitude,
        street: street,
        village: village,
        district: district,
        city: city,
        province: province,
      );
    } catch (e) {
      debugPrint('[LocationService] reverseGeocode fallback: $e');
      return LocationAddressResult(
        latitude: latitude,
        longitude: longitude,
        geocodingWarning:
            'Koordinat GPS tersimpan, namun alamat gagal dikonversi (periksa koneksi internet).',
      );
    }
  }

  Future<bool> _isServiceEnabledSafely() async {
    try {
      return await _driver.isLocationServiceEnabled();
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  String? _resolveStreet(Placemark place) {
    final street = _clean(place.street);
    if (street != null) return street;

    final thoroughfare = _clean(place.thoroughfare);
    final subThoroughfare = _clean(place.subThoroughfare);
    if (thoroughfare != null && subThoroughfare != null) {
      return '$thoroughfare No. $subThoroughfare';
    }
    return thoroughfare ?? subThoroughfare ?? _clean(place.name);
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
