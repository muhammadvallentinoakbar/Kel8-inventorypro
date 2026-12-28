import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:inventory_pro/app/routes/app_pages.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/data/models/category_model.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/models/low_stock_model.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/repositories/notification_repository.dart';
import 'package:inventory_pro/data/repositories/stock_transaction_repository.dart';
import 'package:inventory_pro/data/services/image_picker_service.dart';
import 'package:inventory_pro/data/services/notification_service.dart';
import 'package:inventory_pro/modules/auth/controllers/auth_controller.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';
import 'package:inventory_pro/modules/notifications/controllers/notification_controller.dart';
import 'package:inventory_pro/modules/transactions/controllers/stock_transaction_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SentNotification {
  const _SentNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final String payload;
}

class _FakeNotificationDriver implements LocalNotificationDriver {
  final List<_SentNotification> sent = <_SentNotification>[];
  void Function(String? payload)? _onTap;
  bool supported = true;
  bool permissionGranted = true;

  @override
  Future<bool> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    _onTap = onNotificationTap;
    return true;
  }

  @override
  Future<String?> getLaunchPayload() async => null;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<bool> canRequestPermissionFromUserAction() async => !permissionGranted;

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<String?> getPlatformLimitationReason() async =>
      permissionGranted ? null : 'Izin notifikasi belum aktif.';

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    sent.add(
      _SentNotification(id: id, title: title, body: body, payload: payload),
    );
  }

  void simulateNotificationTap(String payload) {
    _onTap?.call(payload);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  test(
    'Low-stock detection lifecycle prevents duplicates, resets on recovery, and persists across app restarts',
    () async {
      const userId = 'user-test-1';
      final driver = _FakeNotificationDriver();
      final service = NotificationService(driver: driver);
      await service.initialize();

      final repository = NotificationRepository();
      var controller = NotificationController(
        repository: repository,
        notificationService: service,
      );
      controller.onInit();

      ItemModel makeCoffee(int stock) => ItemModel(
        id: 'item-kopi',
        userId: userId,
        categoryId: 'cat-1',
        categoryName: 'Minuman',
        name: 'Kopi Arabika',
        sku: 'KPI-001',
        unit: 'kg',
        stock: stock,
        minStock: 10,
      );

      // 1-2. Stok awal 15, minimum 10 -> aman, tidak ada notifikasi.
      final step1 = await controller.evaluateItems([
        makeCoffee(15),
      ], userId: userId);
      expect(step1.activeLowStockItems, isEmpty);
      expect(step1.newlyTriggeredAlerts, isEmpty);
      expect(driver.sent, isEmpty);

      // 3-6. Stok keluar 7 -> stok menjadi 8 -> masuk daftar & kirim 1 notifikasi.
      final step2 = await controller.evaluateItems([
        makeCoffee(8),
      ], userId: userId);
      expect(step2.activeLowStockItems.length, 1);
      expect(step2.activeLowStockItems.first.currentStock, 8);
      expect(step2.activeLowStockItems.first.shortage, 2);
      expect(step2.newlyTriggeredAlerts.length, 1);
      expect(driver.sent.length, 1);
      expect(driver.sent.first.title, 'Peringatan Stok Menipis!');
      expect(
        driver.sent.first.body,
        contains('Stok Kopi Arabika tersisa 8 kg, batas minimum 10 kg'),
      );
      expect(driver.sent.first.payload, 'item-kopi');

      // 7. Refresh dashboard -> tidak mengirim notifikasi berulang.
      final step3 = await controller.evaluateItems([
        makeCoffee(8),
      ], userId: userId);
      expect(step3.activeLowStockItems.length, 1);
      expect(step3.newlyTriggeredAlerts, isEmpty);
      expect(driver.sent.length, 1);

      // 8-9. Stok masuk 5 -> stok menjadi 13 -> kembali aman, status direset.
      final step4 = await controller.evaluateItems([
        makeCoffee(13),
      ], userId: userId);
      expect(step4.activeLowStockItems, isEmpty);
      expect(step4.recoveredItemIds, ['item-kopi']);
      expect(driver.sent.length, 1);

      // 10-11. Stok keluar 4 -> stok menjadi 9 -> notifikasi baru dikirim.
      final step5 = await controller.evaluateItems([
        makeCoffee(9),
      ], userId: userId);
      expect(step5.activeLowStockItems.length, 1);
      expect(step5.newlyTriggeredAlerts.length, 1);
      expect(driver.sent.length, 2);
      expect(driver.sent.last.body, contains('tersisa 9 kg'));

      // Tandai dibaca sebelum menutup aplikasi.
      await controller.markAsRead('item-kopi', userId: userId);
      expect(controller.unreadCount, 0);

      // 12. Simulasikan tutup & buka aplikasi kembali (instance controller baru, SharedPreferences sama).
      controller.onClose();
      final restartedController = NotificationController(
        repository: NotificationRepository(),
        notificationService: service,
      );
      restartedController.onInit();

      final step6 = await restartedController.evaluateItems([
        makeCoffee(9),
      ], userId: userId);
      expect(step6.activeLowStockItems.length, 1);
      expect(step6.newlyTriggeredAlerts, isEmpty);
      expect(driver.sent.length, 2); // Tidak kirim ulang saat reopen!
      expect(restartedController.unreadCount, 0); // Status dibaca tetap konsisten!
    },
  );

  test('LowStockModel computes shortage and notification text accurately', () {
    const exactMin = ItemModel(
      id: 'i-1',
      userId: 'u-1',
      name: 'Gula Pasir',
      sku: 'GL-01',
      unit: 'pak',
      stock: 5,
      minStock: 5,
    );
    const alertExact = LowStockModel(item: exactMin);
    expect(alertExact.isLowStock, isTrue);
    expect(alertExact.shortage, 0);
    expect(alertExact.statusLabel, 'Stok Menipis');

    final zeroStock = exactMin.copyWith(stock: 0);
    final alertZero = LowStockModel(item: zeroStock);
    expect(alertZero.isOutOfStock, isTrue);
    expect(alertZero.shortage, 5);
    expect(alertZero.statusLabel, 'Stok Habis');
  });

  testWidgets('LowStockPage displays empty state, list, search, category filter, and restock navigation', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Get.put<SupabaseService>(SupabaseService(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<ImagePickerService>(ImagePickerService(), permanent: true);
    Get.put<ItemRepository>(ItemRepository(), permanent: true);
    final itemController = Get.put<ItemController>(
      ItemController(),
      permanent: true,
    );
    Get.put<StockTransactionRepository>(
      StockTransactionRepository(),
      permanent: true,
    );
    Get.put<StockTransactionController>(
      StockTransactionController(),
      permanent: true,
    );
    Get.put<NotificationRepository>(NotificationRepository(), permanent: true);
    final driver = _FakeNotificationDriver();
    final notifService = Get.put<NotificationService>(
      NotificationService(driver: driver),
      permanent: true,
    );
    await notifService.initialize();
    final notifController = Get.put<NotificationController>(
      NotificationController(),
      permanent: true,
    );

    // Initially empty -> Semua Stok Aman
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: Routes.notifications,
        getPages: AppPages.pages,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi Stok Menipis'), findsOneWidget);
    expect(find.text('Semua Stok Aman'), findsOneWidget);

    // Populate categories and low-stock items
    itemController.categories.assignAll([
      const CategoryModel(id: 'cat-minuman', userId: 'u-1', name: 'Minuman'),
      const CategoryModel(id: 'cat-atk', userId: 'u-1', name: 'ATK'),
    ]);
    itemController.items.assignAll([
      const ItemModel(
        id: 'item-1',
        userId: 'u-1',
        categoryId: 'cat-minuman',
        categoryName: 'Minuman',
        name: 'Kopi Arabika',
        sku: 'KPI-001',
        unit: 'kg',
        stock: 4,
        minStock: 10,
      ),
      const ItemModel(
        id: 'item-2',
        userId: 'u-1',
        categoryId: 'cat-atk',
        categoryName: 'ATK',
        name: 'Kertas A4',
        sku: 'KRT-002',
        unit: 'rim',
        stock: 2,
        minStock: 5,
      ),
    ]);
    await notifController.evaluateItems(
      itemController.items.toList(),
      userId: 'u-1',
    );
    await tester.pumpAndSettle();

    expect(find.text('Kopi Arabika'), findsOneWidget);
    expect(find.text('Kertas A4'), findsOneWidget);
    expect(find.text('6 kg'), findsOneWidget); // Shortage 10 - 4 = 6 kg
    expect(find.text('3 rim'), findsOneWidget); // Shortage 5 - 2 = 3 rim

    // Filter by category ATK
    await tester.tap(find.text('ATK'));
    await tester.pumpAndSettle();
    expect(find.text('Kertas A4'), findsOneWidget);
    expect(find.text('Kopi Arabika'), findsNothing);

    // Reset category to Semua and test search
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'KPI');
    await tester.pumpAndSettle();
    expect(find.text('Kopi Arabika'), findsOneWidget);
    expect(find.text('Kertas A4'), findsNothing);

    // Tap Detail Barang -> navigates to ItemDetailPage
    await tester.tap(find.text('Detail Barang'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.text('Kopi Arabika'), findsOneWidget);
  });

  testWidgets('Notification tap navigates to ItemDetailPage and Dashboard displays low-stock badge', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Get.put<SupabaseService>(SupabaseService(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<ImagePickerService>(ImagePickerService(), permanent: true);
    Get.put<ItemRepository>(ItemRepository(), permanent: true);
    final itemController = Get.put<ItemController>(
      ItemController(),
      permanent: true,
    );
    Get.put<StockTransactionRepository>(
      StockTransactionRepository(),
      permanent: true,
    );
    Get.put<StockTransactionController>(
      StockTransactionController(),
      permanent: true,
    );
    Get.put<NotificationRepository>(NotificationRepository(), permanent: true);
    final driver = _FakeNotificationDriver()..permissionGranted = false;
    final notifService = Get.put<NotificationService>(
      NotificationService(driver: driver),
      permanent: true,
    );
    await notifService.initialize();
    final notifController = Get.put<NotificationController>(
      NotificationController(),
      permanent: true,
    );

    itemController.items.assignAll([
      const ItemModel(
        id: 'item-kopi',
        userId: 'u-1',
        name: 'Kopi Arabika',
        sku: 'KPI-001',
        unit: 'kg',
        stock: 5,
        minStock: 10,
      ),
    ]);
    await notifController.evaluateItems(
      itemController.items.toList(),
      userId: 'u-1',
    );
    expect(notifController.unreadCount, 1);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: Routes.dashboard,
        getPages: AppPages.pages,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Notifikasi Stok Menipis'), findsOneWidget);
    expect(find.text('1 notifikasi belum dibaca'), findsOneWidget);

    // Simulate clicking device notification -> navigates to Detail Barang & marks read
    driver.simulateNotificationTap('item-kopi');
    await tester.pumpAndSettle();

    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.text('Kopi Arabika'), findsOneWidget);
    expect(notifController.unreadCount, 0);
  });
}
