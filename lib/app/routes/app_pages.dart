import 'package:get/get.dart';

import '../../modules/auth/views/login_page.dart';
import '../../modules/auth/views/register_page.dart';
import '../../modules/dashboard/views/dashboard_page.dart';
import '../../modules/items/bindings/item_binding.dart';
import '../../modules/items/views/item_detail_page.dart';
import '../../modules/items/views/item_form_page.dart';
import '../../modules/items/views/item_list_page.dart';
import '../../modules/notifications/bindings/notification_binding.dart';
import '../../modules/notifications/views/low_stock_page.dart';
import '../../modules/reports/bindings/report_binding.dart';
import '../../modules/reports/views/report_page.dart';
import '../../modules/transactions/bindings/stock_transaction_binding.dart';
import '../../modules/transactions/views/stock_transaction_page.dart';
import '../../modules/transactions/views/transaction_history_page.dart';
import 'app_routes.dart';

/// Konfigurasi daftar halaman dan routing GetX.
class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage(name: Routes.login, page: () => const LoginPage()),
    GetPage(name: Routes.register, page: () => const RegisterPage()),
    GetPage(
      name: Routes.dashboard,
      page: () => const DashboardPage(),
      binding: StockTransactionBinding(),
    ),
    GetPage(
      name: Routes.items,
      page: () => const ItemListPage(),
      binding: ItemBinding(),
    ),
    GetPage(
      name: Routes.itemForm,
      page: () => const ItemFormPage(),
      binding: ItemBinding(),
    ),
    GetPage(
      name: Routes.itemDetail,
      page: () => const ItemDetailPage(),
      binding: ItemBinding(),
    ),
    GetPage(
      name: Routes.stockTransaction,
      page: () => const StockTransactionPage(),
      binding: StockTransactionBinding(),
    ),
    GetPage(
      name: Routes.transactionHistory,
      page: () => const TransactionHistoryPage(),
      binding: StockTransactionBinding(),
    ),
    GetPage(
      name: Routes.reports,
      page: () => const ReportPage(),
      binding: ReportBinding(),
    ),
    GetPage(
      name: Routes.notifications,
      page: () => const LowStockPage(),
      binding: NotificationBinding(),
    ),
  ];
}
