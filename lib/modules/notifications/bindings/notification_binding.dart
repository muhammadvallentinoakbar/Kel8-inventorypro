import 'package:get/get.dart';

import '../../../data/repositories/notification_repository.dart';
import '../../../data/services/notification_service.dart';
import '../../items/bindings/item_binding.dart';
import '../controllers/notification_controller.dart';

/// Binding GetX untuk modul Notifikasi Stok Menipis.
class NotificationBinding extends Bindings {
  @override
  void dependencies() {
    ItemBinding().dependencies();

    if (!Get.isRegistered<NotificationRepository>()) {
      Get.lazyPut<NotificationRepository>(
        () => NotificationRepository(),
        fenix: true,
      );
    }
    if (!Get.isRegistered<NotificationService>()) {
      Get.lazyPut<NotificationService>(
        () => NotificationService(),
        fenix: true,
      );
    }
    if (!Get.isRegistered<NotificationController>()) {
      Get.lazyPut<NotificationController>(
        () => NotificationController(),
        fenix: true,
      );
    }
  }
}
