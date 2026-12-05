import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../data/remote/supabase_service.dart';
import '../../modules/auth/controllers/auth_controller.dart';
import '../routes/app_routes.dart';

/// Middleware GetX untuk memproteksi halaman yang membutuhkan sesi login.
class AuthMiddleware extends GetMiddleware {
  AuthMiddleware({this.enforceInTestMode = false});

  final bool enforceInTestMode;

  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    if (!enforceInTestMode && (Get.testMode || !SupabaseService.isInitialized)) {
      return null;
    }

    if (!_isUserAuthenticated()) {
      return const RouteSettings(name: Routes.login);
    }
    return null;
  }

  bool _isUserAuthenticated() {
    if (SupabaseService.isInitialized &&
        Get.isRegistered<SupabaseService>() &&
        SupabaseService.to.isAuthenticated) {
      return true;
    }
    if (Get.isRegistered<AuthController>() &&
        Get.find<AuthController>().currentUser.value != null) {
      return true;
    }
    return false;
  }
}

/// Middleware GetX untuk mencegah pengguna yang sudah login membuka halaman Login/Register.
class GuestMiddleware extends GetMiddleware {
  GuestMiddleware({this.enforceInTestMode = false});

  final bool enforceInTestMode;

  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    if (!enforceInTestMode && (Get.testMode || !SupabaseService.isInitialized)) {
      return null;
    }

    final isAuth =
        (SupabaseService.isInitialized &&
            Get.isRegistered<SupabaseService>() &&
            SupabaseService.to.isAuthenticated) ||
        (Get.isRegistered<AuthController>() &&
            Get.find<AuthController>().currentUser.value != null);

    if (isAuth) {
      return const RouteSettings(name: Routes.dashboard);
    }
    return null;
  }
}
