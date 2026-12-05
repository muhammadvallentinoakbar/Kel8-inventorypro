import 'package:get/get.dart';

import '../../../data/repositories/stock_transaction_repository.dart';
import '../../items/bindings/item_binding.dart';
import '../../notifications/bindings/notification_binding.dart';
import '../controllers/stock_transaction_controller.dart';

/// Binding GetX untuk modul transaksi stok (Repository dan Controller).
class StockTransactionBinding extends Bindings {
  @override
  void dependencies() {
    ItemBinding().dependencies();
    NotificationBinding().dependencies();

    if (!Get.isRegistered<StockTransactionRepository>()) {
      Get.lazyPut<StockTransactionRepository>(
        () => StockTransactionRepository(),
        fenix: true,
      );
    }
    if (!Get.isRegistered<StockTransactionController>()) {
      Get.lazyPut<StockTransactionController>(
        () => StockTransactionController(),
        fenix: true,
      );
    }
  }
}
