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
import '../../modules/profile/views/profile_page.dart';
import '../../modules/reports/bindings/report_binding.dart';
import '../../modules/reports/views/report_page.dart';
import '../../modules/sync/bindings/sync_binding.dart';
import '../../modules/transactions/bindings/stock_transaction_binding.dart';
import '../../modules/transactions/views/stock_transaction_page.dart';
import '../../modules/transactions/views/transaction_history_page.dart';
import '../middlewares/auth_middleware.dart';
import 'app_routes.dart';

/// Konfigurasi daftar halaman dan routing GetX beserta middleware proteksi sesi.
class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: Routes.login,
      page: () => const LoginPage(),
      middlewares: [GuestMiddleware()],
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 240),
    ),
    GetPage(
      name: Routes.register,
      page: () => const RegisterPage(),
      middlewares: [GuestMiddleware()],
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 240),
    ),
    GetPage(
      name: Routes.dashboard,
      page: () => const DashboardPage(),
      binding: SyncBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.items,
      page: () => const ItemListPage(),
      binding: ItemBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.itemForm,
      page: () => const ItemFormPage(),
      binding: ItemBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 240),
    ),
    GetPage(
      name: Routes.itemDetail,
      page: () => const ItemDetailPage(),
      binding: ItemBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.stockTransaction,
      page: () => const StockTransactionPage(),
      binding: StockTransactionBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.transactionHistory,
      page: () => const TransactionHistoryPage(),
      binding: StockTransactionBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.reports,
      page: () => const ReportPage(),
      binding: ReportBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.notifications,
      page: () => const LowStockPage(),
      binding: NotificationBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: Routes.profile,
      page: () => const ProfilePage(),
      binding: SyncBinding(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
