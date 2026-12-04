import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';

/// Service GetX untuk mengelola koneksi Supabase dan autentikasi email/password.
class SupabaseService extends GetxService {
  static bool _isInitialized = false;

  /// Menandakan apakah `Supabase.initialize` sudah pernah dijalankan.
  static bool get isInitialized => _isInitialized;

  /// Menginisialisasi Supabase tepat satu kali jika kredensial sudah dikonfigurasi.
  ///
  /// Mengembalikan `true` jika berhasil diinisialisasi (atau sudah pernah
  /// diinisialisasi), dan `false` jika URL / Publishable Key belum diisi.
  static Future<bool> initializeOnce() async {
    if (_isInitialized) {
      return true;
    }

    if (!SupabaseConfig.isConfigured) {
      debugPrint(
        '[SupabaseService] Supabase belum dikonfigurasi. '
        'Isi SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY di '
        'lib/core/config/supabase_config.dart atau melalui --dart-define.',
      );
      return false;
    }

    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl.trim(),
      publishableKey: SupabaseConfig.supabasePublishableKey.trim(),
    );

    _isInitialized = true;
    return true;
  }

  /// Akses singleton client Supabase.
  SupabaseClient get client {
    if (!_isInitialized) {
      throw StateError(
        'Supabase belum diinisialisasi. Pastikan SUPABASE_URL dan '
        'SUPABASE_PUBLISHABLE_KEY sudah diisi sebelum mengakses client.',
      );
    }
    return Supabase.instance.client;
  }

  /// Shortcut akses instance melalui GetX (`SupabaseService.to`).
  static SupabaseService get to => Get.find<SupabaseService>();

  /// Session pengguna yang sedang aktif, atau `null` jika belum login.
  Session? get currentSession =>
      _isInitialized ? client.auth.currentSession : null;

  /// Data pengguna yang sedang login, atau `null` jika belum login.
  User? get currentUser => _isInitialized ? client.auth.currentUser : null;

  /// Memeriksa status autentikasi saat ini.
  bool get isAuthenticated => currentSession != null;

  /// Stream perubahan status autentikasi (login, logout, token refresh, dll).
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  /// Registrasi pengguna baru menggunakan email dan password.
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) async {
    return client.auth.signUp(
      email: email.trim(),
      password: password,
      data: data,
    );
  }

  /// Login pengguna menggunakan email dan password.
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Logout pengguna dari session aktif.
  Future<void> signOut() async {
    await client.auth.signOut();
  }
}
