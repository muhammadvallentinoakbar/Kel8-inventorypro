import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/remote/supabase_service.dart';
import '../../items/controllers/item_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';
import '../../transactions/controllers/stock_transaction_controller.dart';

/// Controller GetX untuk mengelola autentikasi pengguna (Login, Register, Logout, Session).
class AuthController extends GetxController {
  final SupabaseService _supabaseService = SupabaseService.to;

  final RxBool isLoading = false.obs;
  final RxBool obscureLoginPassword = true.obs;
  final RxBool obscureRegisterPassword = true.obs;
  final RxBool obscureConfirmPassword = true.obs;
  final Rxn<User> currentUser = Rxn<User>();

  StreamSubscription<AuthState>? _authSubscription;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _supabaseService.currentUser;
    if (SupabaseService.isInitialized) {
      _authSubscription = _supabaseService.authStateChanges.listen((authState) {
        currentUser.value = authState.session?.user;
      });
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    super.onClose();
  }

  /// Nama pengguna yang sedang login (dari metadata `full_name` atau email).
  String get displayName {
    final user = currentUser.value;
    if (user == null) return 'Pengguna';
    final fullName = user.userMetadata?['full_name']?.toString().trim();
    if (fullName != null && fullName.isNotEmpty) {
      return fullName;
    }
    return user.email ?? 'Pengguna';
  }

  /// Email pengguna yang sedang login.
  String get userEmail => currentUser.value?.email ?? '-';

  /// Validasi input nama lengkap.
  String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    if (trimmed.length < 2) {
      return 'Nama lengkap minimal 2 karakter.';
    }
    return null;
  }

  /// Validasi input email.
  String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  /// Validasi input password.
  String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Password wajib diisi.';
    }
    if (password.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  /// Validasi konfirmasi password agar sama dengan password.
  String? validateConfirmPassword(String? value, String password) {
    final confirm = value ?? '';
    if (confirm.isEmpty) {
      return 'Konfirmasi password wajib diisi.';
    }
    if (confirm != password) {
      return 'Konfirmasi password tidak cocok.';
    }
    return null;
  }

  /// Login dengan email dan password, lalu arahkan ke Dashboard jika berhasil.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final response = await _supabaseService.signInWithEmail(
        email: email,
        password: password,
      );

      if (response.session != null) {
        currentUser.value = response.user;
        if (Get.isRegistered<SyncController>()) {
          await Get.find<SyncController>().initializeForAuthenticatedUser(
            triggerSync: true,
          );
        }
        if (Get.isRegistered<ItemController>()) {
          await Get.find<ItemController>().loadFromLocalOnly();
        }
        if (Get.isRegistered<StockTransactionController>()) {
          await Get.find<StockTransactionController>().loadFromLocalOnly();
        }
        _showMessage(
          title: 'Login Berhasil',
          message: 'Selamat datang kembali, $displayName.',
        );
        Get.offAllNamed(Routes.dashboard);
      } else {
        _showMessage(
          title: 'Login Gagal',
          message: 'Sesi tidak ditemukan. Silakan coba lagi.',
          isError: true,
        );
      }
    } on AuthException catch (e) {
      _showMessage(
        title: 'Login Gagal',
        message: _mapAuthError(e.message),
        isError: true,
      );
    } catch (e) {
      _showMessage(
        title: 'Login Gagal',
        message: 'Terjadi kesalahan saat login. Periksa koneksi internet Anda.',
        isError: true,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Registrasi akun baru menggunakan nama, email, dan password.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final response = await _supabaseService.signUpWithEmail(
        email: email,
        password: password,
        data: {'full_name': name.trim()},
      );

      if (response.session != null) {
        currentUser.value = response.user;
        if (Get.isRegistered<SyncController>()) {
          await Get.find<SyncController>().initializeForAuthenticatedUser(
            triggerSync: true,
          );
        }
        _showMessage(
          title: 'Registrasi Berhasil',
          message: 'Akun berhasil dibuat. Selamat datang di InventoryPro!',
        );
        Get.offAllNamed(Routes.dashboard);
      } else if (response.user != null) {
        _showMessage(
          title: 'Registrasi Berhasil',
          message:
              'Akun berhasil dibuat. Silakan cek email Anda untuk verifikasi sebelum login.',
        );
        Get.offAllNamed(Routes.login);
      } else {
        _showMessage(
          title: 'Registrasi Gagal',
          message: 'Tidak dapat memproses pendaftaran. Silakan coba lagi.',
          isError: true,
        );
      }
    } on AuthException catch (e) {
      _showMessage(
        title: 'Registrasi Gagal',
        message: _mapAuthError(e.message),
        isError: true,
      );
    } catch (e) {
      _showMessage(
        title: 'Registrasi Gagal',
        message:
            'Terjadi kesalahan saat registrasi. Periksa koneksi internet Anda.',
        isError: true,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Logout dari session aktif dan arahkan kembali ke halaman Login.
  Future<void> logout() async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      await _supabaseService.signOut();
      currentUser.value = null;
      if (Get.isRegistered<ItemController>()) {
        Get.find<ItemController>().clearLocalState();
      }
      if (Get.isRegistered<NotificationController>()) {
        Get.find<NotificationController>().clearLocalState();
      }
      if (Get.isRegistered<StockTransactionController>()) {
        Get.find<StockTransactionController>().clearLocalState();
      }
      if (Get.isRegistered<SyncController>()) {
        Get.find<SyncController>().clearLocalState();
      }
      _showMessage(
        title: 'Logout Berhasil',
        message: 'Anda telah keluar dari akun.',
      );
      Get.offAllNamed(Routes.login);
    } catch (e) {
      _showMessage(
        title: 'Logout Gagal',
        message: 'Gagal keluar dari akun. Silakan coba lagi.',
        isError: true,
      );
    } finally {
      isLoading.value = false;
    }
  }

  String _mapAuthError(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau password salah.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('user already registered')) {
      return 'Email sudah terdaftar. Silakan gunakan email lain atau login.';
    }
    if (lower.contains('password should be at least')) {
      return 'Password minimal 6 karakter.';
    }
    return rawMessage;
  }

  void _showMessage({
    required String title,
    required String message,
    bool isError = false,
  }) {
    if (Get.testMode || Get.overlayContext == null) return;
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }
}
