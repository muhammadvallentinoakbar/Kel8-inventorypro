import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
  locationNotFound,
  unsupported,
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
    this.country,
    this.postalCode,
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

  /// Negara (`country`).
  final String? country;

  /// Kode pos (`postalCode`).
  final String? postalCode;

  /// Pesan peringatan jika koordinat berhasil diambil tetapi reverse geocoding gagal.
  final String? geocodingWarning;

  bool get hasAddressDetails =>
      _nonEmpty(street) != null ||
      _nonEmpty(village) != null ||
      _nonEmpty(district) != null ||
      _nonEmpty(city) != null ||
      _nonEmpty(province) != null ||
      _nonEmpty(country) != null ||
      _nonEmpty(postalCode) != null;

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get formattedAddress {
    final parts = <String>[];
    for (final raw in [
      street,
      village,
      district,
      city,
      province,
      postalCode,
      country,
    ]) {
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

/// Implementasi default [LocationDriver] menggunakan `geolocator`, plugin
/// `geocoding` (Android/iOS), dan fallback Reverse Geocoding OpenStreetMap
/// Nominatim via `dio` (untuk Web, Desktop, atau ketika geocoder native kosong)
/// tanpa mengekspos API key rahasia di frontend.
class FlutterLocationDriver implements LocationDriver {
  FlutterLocationDriver({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: const {'Accept': 'application/json'},
            ),
          );

  final Dio _dio;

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
    final LocationSettings settings = kIsWeb
        ? WebSettings(
            accuracy: LocationAccuracy.high,
            maximumAge: Duration.zero,
            timeLimit: const Duration(seconds: 20),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 20),
          );

    return Geolocator.getCurrentPosition(locationSettings: settings);
  }

  @override
  Future<List<Placemark>> placemarkFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    if (!kIsWeb && GeocodingPlatformFactory.instance != null) {
      try {
        final geocoder = Geocoding(locale: const Locale('id', 'ID'));
        final nativeResults = await geocoder.placemarkFromCoordinates(
          latitude,
          longitude,
        );
        if (nativeResults.isNotEmpty) {
          return nativeResults;
        }
      } on MissingPluginException {
        // Lanjut ke Nominatim HTTP reverse geocoding.
      } on UnimplementedError {
        // Lanjut ke Nominatim HTTP reverse geocoding.
      }
    }

    final response = await _dio.get<Map<String, dynamic>>(
      'https://nominatim.openstreetmap.org/reverse',
      queryParameters: <String, dynamic>{
        'format': 'jsonv2',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'addressdetails': 1,
        'accept-language': 'id',
      },
    );

    final data = response.data;
    if (data == null) return const [];
    final placemark = parseNominatimResponse(data);
    return placemark == null ? const [] : <Placemark>[placemark];
  }

  /// Mengonversi payload JSON Nominatim menjadi [Placemark] terstruktur
  /// untuk alamat Indonesia (jalan, kelurahan/desa, kecamatan, kota, provinsi, kode pos).
  static Placemark? parseNominatimResponse(Map<String, dynamic> data) {
    final rawAddress = data['address'];
    final address = rawAddress is Map<String, dynamic>
        ? rawAddress
        : (rawAddress is Map
              ? Map<String, dynamic>.from(rawAddress)
              : const <String, dynamic>{});

    final displayName = _firstNonEmpty([data['display_name']?.toString()]);
    if (address.isEmpty && displayName == null) {
      return null;
    }

    final road = _firstNonEmpty([
      address['road']?.toString(),
      address['pedestrian']?.toString(),
      address['footway']?.toString(),
      address['residential']?.toString(),
      address['highway']?.toString(),
      data['name']?.toString(),
    ]);
    final houseNumber = _firstNonEmpty([address['house_number']?.toString()]);
    final street = (road != null && houseNumber != null)
        ? '$road No. $houseNumber'
        : (road ?? displayName?.split(',').first.trim());

    final village = _firstNonEmpty([
      address['village']?.toString(),
      address['suburb']?.toString(),
      address['neighbourhood']?.toString(),
      address['quarter']?.toString(),
      address['hamlet']?.toString(),
    ]);

    final district = _firstNonEmpty([
      address['city_district']?.toString(),
      address['subdistrict']?.toString(),
      address['district']?.toString(),
      address['municipality']?.toString(),
    ]);

    final city = _firstNonEmpty([
      address['city']?.toString(),
      address['town']?.toString(),
      address['regency']?.toString(),
      address['county']?.toString(),
    ]);

    final province = _firstNonEmpty([
      address['state']?.toString(),
      address['region']?.toString(),
      address['province']?.toString(),
    ]);

    final postalCode = _firstNonEmpty([address['postcode']?.toString()]);

    return Placemark(
      name: _firstNonEmpty([data['name']?.toString(), street]),
      street: street,
      thoroughfare: road,
      subThoroughfare: houseNumber,
      subLocality: village,
      locality: district,
      subAdministrativeArea: city,
      administrativeArea: province,
      postalCode: postalCode,
      country: _firstNonEmpty([address['country']?.toString()]),
    );
  }

  static String? _firstNonEmpty(List<String?> candidates) {
    for (final raw in candidates) {
      final trimmed = raw?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  @override
  Future<bool> openLocationSettings() {
    return Geolocator.openLocationSettings();
  }
}

/// Service GetX untuk memeriksa GPS, meminta izin lokasi, mengambil koordinat
/// real-time (latitude & longitude), serta mengonversi koordinat menjadi alamat terstruktur.
class LocationService extends GetxService {
  LocationService({
    LocationDriver? driver,
    this.permissionService,
  }) : _driver = driver ?? FlutterLocationDriver();

  final LocationDriver _driver;
  final PermissionService? permissionService;

  static LocationService get to => Get.find<LocationService>();

  /// URL peta OpenStreetMap untuk meninjau koordinat GPS tanpa API key.
  static Uri buildOpenStreetMapUri(double latitude, double longitude) {
    final lat = latitude.toStringAsFixed(6);
    final lon = longitude.toStringAsFixed(6);
    return Uri.parse('https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=17/$lat/$lon');
  }

  /// URL Google Maps untuk meninjau koordinat GPS di aplikasi peta / browser.
  static Uri buildGoogleMapsUri(double latitude, double longitude) {
    final lat = latitude.toStringAsFixed(6);
    final lon = longitude.toStringAsFixed(6);
    return Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lon');
  }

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

    // 2. Pastikan izin dari sisi Geolocator / Browser Geolocation API aktif.
    try {
      var geoPermission = await _driver.checkPermission();
      if (geoPermission == LocationPermission.denied) {
        geoPermission = await _driver.requestPermission();
      }
      if (geoPermission == LocationPermission.denied) {
        throw const LocationFetchException(
          LocationErrorCode.permissionDenied,
          'Izin lokasi ditolak oleh pengguna. Izinkan akses lokasi lalu coba lagi.',
        );
      }
      if (geoPermission == LocationPermission.deniedForever) {
        throw const LocationFetchException(
          LocationErrorCode.permissionDeniedForever,
          'Izin lokasi ditolak secara permanen. Aktifkan izin lokasi di Pengaturan Browser atau Perangkat.',
        );
      }
    } on LocationFetchException {
      rethrow;
    } on UnimplementedError {
      throw const LocationFetchException(
        LocationErrorCode.unsupported,
        'Layanan Geolocation belum didukung pada platform ini.',
      );
    } on UnsupportedError {
      throw const LocationFetchException(
        LocationErrorCode.unsupported,
        'Browser atau perangkat ini tidak mendukung Geolocation API.',
      );
    } on MissingPluginException {
      // Abaikan jika implementasi platform tidak menyediakan checkPermission terpisah.
    } catch (e) {
      if (_looksLikeUnsupportedGeolocation(e)) {
        throw const LocationFetchException(
          LocationErrorCode.unsupported,
          'Browser atau perangkat ini tidak mendukung Geolocation API.',
        );
      }
      throw LocationFetchException(
        LocationErrorCode.failed,
        'Gagal memeriksa izin lokasi: $e',
      );
    }

    // 3. Ambil koordinat GPS dengan akurasi tinggi.
    final Position position;
    try {
      position = await _driver.getCurrentPosition();
      if (!position.latitude.isFinite || !position.longitude.isFinite) {
        throw const LocationFetchException(
          LocationErrorCode.locationNotFound,
          'Koordinat lokasi tidak valid atau tidak ditemukan. Coba lagi di area terbuka.',
        );
      }
    } on LocationFetchException {
      rethrow;
    } on TimeoutException {
      throw const LocationFetchException(
        LocationErrorCode.timeout,
        'Waktu pencarian sinyal GPS habis. Pastikan GPS aktif dan coba lagi.',
      );
    } on LocationServiceDisabledException {
      throw const LocationFetchException(
        LocationErrorCode.serviceDisabled,
        'Layanan GPS perangkat sedang nonaktif. Silakan aktifkan GPS terlebih dahulu.',
      );
    } on PermissionDeniedException {
      throw const LocationFetchException(
        LocationErrorCode.permissionDenied,
        'Akses lokasi ditolak oleh pengguna atau browser.',
      );
    } on UnimplementedError {
      throw const LocationFetchException(
        LocationErrorCode.unsupported,
        'Layanan Geolocation belum didukung pada platform ini.',
      );
    } on UnsupportedError {
      throw const LocationFetchException(
        LocationErrorCode.unsupported,
        'Browser atau perangkat ini tidak mendukung Geolocation API.',
      );
    } on PlatformException catch (e) {
      if (_looksLikeUnsupportedGeolocation(e)) {
        throw const LocationFetchException(
          LocationErrorCode.unsupported,
          'Browser atau perangkat ini tidak mendukung Geolocation API.',
        );
      }
      throw LocationFetchException(
        LocationErrorCode.locationNotFound,
        'Lokasi GPS tidak ditemukan: ${e.message ?? e.code}',
      );
    } catch (e) {
      if (_looksLikeUnsupportedGeolocation(e)) {
        throw const LocationFetchException(
          LocationErrorCode.unsupported,
          'Browser atau perangkat ini tidak mendukung Geolocation API.',
        );
      }
      throw LocationFetchException(
        LocationErrorCode.locationNotFound,
        'Lokasi tidak ditemukan atau gagal mengambil koordinat GPS: $e',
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
              'Koordinat berhasil diambil, tetapi detail alamat tidak ditemukan pada peta.',
        );
      }

      final place = placemarks.first;
      final street = _resolveStreet(place);
      final village = _clean(place.subLocality);
      final district = _clean(place.locality);
      final city = _clean(place.subAdministrativeArea);
      final province = _clean(place.administrativeArea);
      final country = _clean(place.country);
      final postalCode = _clean(place.postalCode);

      final result = LocationAddressResult(
        latitude: latitude,
        longitude: longitude,
        street: street,
        village: village,
        district: district,
        city: city,
        province: province,
        country: country,
        postalCode: postalCode,
      );

      if (!result.hasAddressDetails) {
        return LocationAddressResult(
          latitude: latitude,
          longitude: longitude,
          geocodingWarning:
              'Koordinat berhasil diambil, tetapi komponen alamat tidak ditemukan atau belum lengkap.',
        );
      }

      return result;
    } catch (e) {
      debugPrint('[LocationService] reverseGeocode fallback: $e');
      final offline = _looksLikeNetworkError(e);
      return LocationAddressResult(
        latitude: latitude,
        longitude: longitude,
        geocodingWarning: offline
            ? 'Koneksi internet terputus. Koordinat GPS tetap tersimpan, namun alamat gagal dikonversi.'
            : 'Koordinat GPS berhasil diambil, namun alamat gagal dikonversi (Reverse Geocoding gagal).',
      );
    }
  }

  Future<bool> _isServiceEnabledSafely() async {
    try {
      return await _driver.isLocationServiceEnabled();
    } on UnimplementedError {
      throw const LocationFetchException(
        LocationErrorCode.unsupported,
        'Layanan Geolocation belum didukung pada platform ini.',
      );
    } on UnsupportedError {
      throw const LocationFetchException(
        LocationErrorCode.unsupported,
        'Browser atau perangkat ini tidak mendukung Geolocation API.',
      );
    } on MissingPluginException {
      return false;
    } catch (e) {
      if (_looksLikeUnsupportedGeolocation(e)) {
        throw const LocationFetchException(
          LocationErrorCode.unsupported,
          'Browser atau perangkat ini tidak mendukung Geolocation API.',
        );
      }
      return false;
    }
  }

  bool _looksLikeUnsupportedGeolocation(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('not supported') ||
        text.contains('geolocation is not available') ||
        text.contains('only secure origins');
  }

  bool _looksLikeNetworkError(Object error) {
    if (error is DioException) {
      return error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout;
    }
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network') ||
        text.contains('offline') ||
        text.contains('connection');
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
