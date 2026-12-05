import 'package:get/get.dart';

import '../../../data/repositories/sync_repository.dart';
import '../../../data/services/connectivity_service.dart';
import '../../items/bindings/item_binding.dart';
import '../../transactions/bindings/stock_transaction_binding.dart';
import '../controllers/sync_controller.dart';

/// Binding GetX untuk modul sinkronisasi & profil.
class SyncBinding extends Bindings {
  @override
  void dependencies() {
    ItemBinding().dependencies();
    StockTransactionBinding().dependencies();

    if (!Get.isRegistered<ConnectivityService>()) {
      Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
    }
    if (!Get.isRegistered<SyncRepository>()) {
      Get.lazyPut<SyncRepository>(() => SyncRepository(), fenix: true);
    }
    if (!Get.isRegistered<SyncController>()) {
      Get.lazyPut<SyncController>(() => SyncController(), fenix: true);
    }
  }
}
