import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Abstraksi driver konektivitas agar mudah diuji melalui unit test.
abstract class ConnectivityDriver {
  Future<bool> checkIsOnline();
  Stream<bool> get onConnectivityChanged;
}

/// Implementasi default [ConnectivityDriver] menggunakan `connectivity_plus`.
class PlusConnectivityDriver implements ConnectivityDriver {
  PlusConnectivityDriver({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool isAnyConnected(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  @override
  Future<bool> checkIsOnline() async {
    final results = await _connectivity.checkConnectivity();
    return isAnyConnected(results);
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map(isAnyConnected);
  }
}

/// Service GetX untuk mendeteksi status koneksi internet secara reaktif.
class ConnectivityService extends GetxService {
  ConnectivityService({ConnectivityDriver? driver})
    : _driver = driver ?? PlusConnectivityDriver();

  final ConnectivityDriver _driver;

  final RxBool isOnline = true.obs;
  StreamSubscription<bool>? _subscription;
  bool _initialized = false;

  static ConnectivityService get to => Get.find<ConnectivityService>();

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (Get.testMode && _driver is PlusConnectivityDriver) {
      isOnline.value = true;
      return;
    }

    try {
      isOnline.value = await _driver.checkIsOnline();
      _subscription = _driver.onConnectivityChanged.listen((connected) {
        isOnline.value = connected;
      });
    } catch (e) {
      debugPrint('[ConnectivityService] initialize error: $e');
      isOnline.value = true;
    }
  }

  /// Memeriksa status koneksi internet terbaru secara langsung.
  Future<bool> refreshConnectionStatus() async {
    if (Get.testMode && _driver is PlusConnectivityDriver) {
      return isOnline.value;
    }
    try {
      final online = await _driver.checkIsOnline();
      isOnline.value = online;
      return online;
    } catch (e) {
      debugPrint('[ConnectivityService] check error: $e');
      return isOnline.value;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
