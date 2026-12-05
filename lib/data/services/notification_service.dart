import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../../core/theme/inventory_palette.dart';
import '../models/low_stock_model.dart';

/// Hasil pengiriman notifikasi untuk satu barang stok menipis.
enum NotificationDeliveryMode {
  deviceNotification,
  inAppFallback,
  skippedInTestMode,
}

/// Abstraksi driver notifikasi lokal agar mudah diuji secara unit test.
abstract class LocalNotificationDriver {
  Future<bool> initialize({
    required void Function(String? payload) onNotificationTap,
  });

  Future<String?> getLaunchPayload();

  Future<bool> isSupported();

  Future<bool> hasPermission();

  Future<bool> canRequestPermissionFromUserAction();

  Future<bool> requestPermission();

  Future<String?> getPlatformLimitationReason();

  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
  });
}

/// Implementasi default [LocalNotificationDriver] menggunakan `flutter_local_notifications`.
class FlutterLocalNotificationDriver implements LocalNotificationDriver {
  FlutterLocalNotificationDriver({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const String _androidChannelId = 'inventorypro_low_stock_channel';
  static const String _androidChannelName = 'Peringatan Stok Menipis';
  static const String _androidChannelDescription =
      'Notifikasi saat stok barang mencapai atau berada di bawah batas minimum.';

  bool _initialized = false;

  @override
  Future<bool> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    if (kIsWeb && !WebFlutterLocalNotificationsPlugin.isSupported) {
      _initialized = false;
      return false;
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      linux: LinuxInitializationSettings(defaultActionName: 'Buka Detail'),
      windows: WindowsInitializationSettings(
        appName: 'InventoryPro',
        appUserModelId: 'com.example.inventory_pro',
        guid: 'd4a7c8b2-1e3f-4a9b-8c2d-9f0e1a2b3c4d',
      ),
      web: WebInitializationSettings(),
    );

    final ok = await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        onNotificationTap(response.payload);
      },
    );
    _initialized = ok ?? false;
    return _initialized;
  }

  @override
  Future<String?> getLaunchPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details != null && details.didNotificationLaunchApp) {
        return details.notificationResponse?.payload;
      }
    } catch (_) {
      // Abaikan jika platform tidak mendukung launch details.
    }
    return null;
  }

  @override
  Future<bool> isSupported() async {
    if (kIsWeb) {
      return WebFlutterLocalNotificationsPlugin.isSupported && _initialized;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  @override
  Future<bool> hasPermission() async {
    if (kIsWeb) {
      if (!WebFlutterLocalNotificationsPlugin.isSupported || !_initialized) {
        return false;
      }
      final webPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      return webPlugin?.permissionStatus == WebNotificationPermission.granted;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return (await androidPlugin?.areNotificationsEnabled()) ?? true;
    }

    return true;
  }

  @override
  Future<bool> canRequestPermissionFromUserAction() async {
    if (kIsWeb) {
      if (!WebFlutterLocalNotificationsPlugin.isSupported || !_initialized) {
        return false;
      }
      final webPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      return webPlugin?.permissionStatus ==
          WebNotificationPermission.defaultPermissions;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return !(await hasPermission());
    }

    return false;
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) {
      if (!WebFlutterLocalNotificationsPlugin.isSupported || !_initialized) {
        return false;
      }
      final webPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      return (await webPlugin?.requestNotificationsPermission()) ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return (await androidPlugin?.requestNotificationsPermission()) ?? true;
    }

    return true;
  }

  @override
  Future<String?> getPlatformLimitationReason() async {
    if (kIsWeb) {
      if (!WebFlutterLocalNotificationsPlugin.isSupported) {
        return 'Browser ini tidak mendukung Web Notification API. '
            'Peringatan stok menipis ditampilkan langsung di dalam aplikasi.';
      }
      if (!_initialized) {
        return 'Notifikasi browser tidak dapat diaktifkan pada konteks ini '
            '(Service Worker memerlukan HTTPS atau localhost). '
            'Peringatan tetap ditampilkan di dalam aplikasi.';
      }
      final webPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      final status = webPlugin?.permissionStatus;
      if (status == WebNotificationPermission.denied) {
        return 'Izin notifikasi browser diblokir. Aktifkan izin notifikasi di '
            'pengaturan situs browser Anda. Peringatan dalam aplikasi tetap aktif.';
      }
      if (status != WebNotificationPermission.granted) {
        return 'Notifikasi browser belum diizinkan. Browser mewajibkan izin '
            'melalui klik tombol pengguna; peringatan dalam aplikasi tetap aktif.';
      }
      return null;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final enabled = await hasPermission();
      if (!enabled) {
        return 'Izin notifikasi Android belum aktif. Aktifkan izin notifikasi '
            'agar peringatan muncul di bilah notifikasi perangkat.';
      }
    }

    return null;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    final details = NotificationDetails(
      android: const AndroidNotificationDetails(
        _androidChannelId,
        _androidChannelName,
        channelDescription: _androidChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      web: WebNotificationDetails(
        iconUrl: Uri.parse('icons/Icon-192.png'),
      ),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }
}

/// Service GetX untuk mengelola inisialisasi, izin, dan pengiriman notifikasi
/// lokal lintas platform (Android dan Flutter Web).
class NotificationService extends GetxService {
  NotificationService({LocalNotificationDriver? driver})
    : _driver = driver ?? FlutterLocalNotificationDriver();

  final LocalNotificationDriver _driver;

  final RxBool isInitialized = false.obs;
  final RxBool isSupported = false.obs;
  final RxBool hasPermission = false.obs;
  final RxBool canRequestPermission = false.obs;
  final RxnString platformLimitationMessage = RxnString();

  void Function(String itemId)? _onNotificationTap;
  String? _pendingLaunchItemId;

  static NotificationService get to => Get.find<NotificationService>();

  /// Mendaftarkan callback ketika pengguna mengetuk notifikasi perangkat.
  void setOnNotificationTap(void Function(String itemId)? callback) {
    _onNotificationTap = callback;
    final pending = _pendingLaunchItemId;
    if (callback != null && pending != null && pending.isNotEmpty) {
      _pendingLaunchItemId = null;
      callback(pending);
    }
  }

  /// Menginisialisasi plugin notifikasi lokal sesuai kapabilitas platform.
  Future<void> initialize({
    void Function(String itemId)? onNotificationTap,
  }) async {
    if (onNotificationTap != null) {
      _onNotificationTap = onNotificationTap;
    }

    if (Get.testMode && _driver is FlutterLocalNotificationDriver) {
      isInitialized.value = false;
      isSupported.value = false;
      hasPermission.value = false;
      canRequestPermission.value = false;
      return;
    }

    try {
      final ok = await _driver.initialize(
        onNotificationTap: _handleRawPayloadTap,
      );
      isInitialized.value = ok;

      // Pada Android, minta izin notifikasi saat startup (Android 13+ / API 33+).
      // Pada Web, jangan minta otomatis tanpa gesture pengguna karena browser menolak.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _driver.requestPermission();
      }

      await refreshPlatformStatus();

      final launchPayload = await _driver.getLaunchPayload();
      if (launchPayload != null && launchPayload.trim().isNotEmpty) {
        _handleRawPayloadTap(launchPayload);
      }
    } catch (e) {
      debugPrint('[NotificationService] initialize error: $e');
      isInitialized.value = false;
      isSupported.value = false;
      hasPermission.value = false;
      platformLimitationMessage.value =
          'Notifikasi perangkat tidak tersedia. Peringatan tetap tampil di dalam aplikasi.';
    }
  }

  /// Memperbarui status dukungan & izin notifikasi pada platform saat ini.
  Future<void> refreshPlatformStatus() async {
    try {
      isSupported.value = await _driver.isSupported();
      hasPermission.value = await _driver.hasPermission();
      canRequestPermission.value =
          await _driver.canRequestPermissionFromUserAction();
      platformLimitationMessage.value =
          await _driver.getPlatformLimitationReason();
    } catch (e) {
      debugPrint('[NotificationService] refreshPlatformStatus error: $e');
    }
  }

  /// Meminta izin notifikasi melalui aksi eksplisit pengguna (wajib untuk Web).
  Future<bool> requestPermissionFromUserAction() async {
    try {
      final granted = await _driver.requestPermission();
      await refreshPlatformStatus();
      return granted;
    } catch (e) {
      debugPrint('[NotificationService] requestPermission error: $e');
      await refreshPlatformStatus();
      return false;
    }
  }

  /// Mengirim notifikasi untuk daftar peringatan stok menipis yang baru terpicu.
  Future<NotificationDeliveryMode> notifyLowStockAlerts(
    List<LowStockModel> alerts,
  ) async {
    if (alerts.isEmpty) {
      return NotificationDeliveryMode.skippedInTestMode;
    }

    await refreshPlatformStatus();

    final canUseDeviceChannel =
        isInitialized.value && isSupported.value && hasPermission.value;

    if (canUseDeviceChannel) {
      try {
        for (final alert in alerts) {
          await _driver.show(
            id: notificationIdForItem(alert.itemId),
            title: alert.notificationTitle,
            body: alert.notificationBody,
            payload: alert.itemId,
          );
        }
        return NotificationDeliveryMode.deviceNotification;
      } catch (e) {
        debugPrint('[NotificationService] show error, falling back: $e');
      }
    }

    _showInAppWarning(alerts);
    return NotificationDeliveryMode.inAppFallback;
  }

  /// Menghasilkan ID integer positif yang stabil untuk tiap [itemId].
  static int notificationIdForItem(String itemId) {
    return itemId.hashCode & 0x7fffffff;
  }

  void _handleRawPayloadTap(String? payload) {
    final itemId = payload?.trim() ?? '';
    if (itemId.isEmpty) return;

    final callback = _onNotificationTap;
    if (callback != null) {
      callback(itemId);
    } else {
      _pendingLaunchItemId = itemId;
    }
  }

  void _showInAppWarning(List<LowStockModel> alerts) {
    if (Get.testMode || Get.overlayContext == null) return;

    final first = alerts.first;
    final message = alerts.length == 1
        ? first.notificationBody
        : '${alerts.length} barang mencapai stok minimum (termasuk ${first.item.name}: '
              'sisa ${first.currentStock} ${first.item.unit}).';

    Get.snackbar(
      first.notificationTitle,
      message,
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(16),
      backgroundColor: InventoryPalette.accentAmber,
      colorText: InventoryPalette.slateDark,
      icon: const Icon(
        Icons.warning_amber_rounded,
        color: InventoryPalette.slateDark,
      ),
      duration: const Duration(seconds: 4),
    );
  }
}
