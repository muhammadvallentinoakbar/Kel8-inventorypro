import 'package:get/get.dart';

import '../../../data/repositories/item_repository.dart';
import '../../../data/services/image_picker_service.dart';
import '../../../data/services/location_service.dart';
import '../../../data/services/permission_service.dart';
import '../controllers/item_controller.dart';

/// Binding GetX untuk modul manajemen barang (Service, Repository, dan Controller).
class ItemBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<PermissionService>()) {
      Get.lazyPut<PermissionService>(() => PermissionService(), fenix: true);
    }
    if (!Get.isRegistered<ImagePickerService>()) {
      Get.lazyPut<ImagePickerService>(
        () => ImagePickerService(
          permissionService: Get.find<PermissionService>(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<LocationService>()) {
      Get.lazyPut<LocationService>(
        () => LocationService(
          permissionService: Get.find<PermissionService>(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<ItemRepository>()) {
      Get.lazyPut<ItemRepository>(() => ItemRepository(), fenix: true);
    }
    if (!Get.isRegistered<ItemController>()) {
      Get.lazyPut<ItemController>(() => ItemController(), fenix: true);
    }
  }
}
