import 'package:get/get.dart';

import '../../../data/repositories/item_repository.dart';
import '../../../data/services/image_picker_service.dart';
import '../controllers/item_controller.dart';

/// Binding GetX untuk modul manajemen barang (Service, Repository, dan Controller).
class ItemBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ImagePickerService>()) {
      Get.lazyPut<ImagePickerService>(() => ImagePickerService(), fenix: true);
    }
    if (!Get.isRegistered<ItemRepository>()) {
      Get.lazyPut<ItemRepository>(() => ItemRepository(), fenix: true);
    }
    if (!Get.isRegistered<ItemController>()) {
      Get.lazyPut<ItemController>(() => ItemController(), fenix: true);
    }
  }
}
