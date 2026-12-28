import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:inventory_pro/app/routes/app_pages.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/core/theme/app_theme.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/repositories/notification_repository.dart';
import 'package:inventory_pro/data/repositories/stock_transaction_repository.dart';
import 'package:inventory_pro/data/repositories/sync_repository.dart';
import 'package:inventory_pro/data/services/connectivity_service.dart';
import 'package:inventory_pro/data/services/image_picker_service.dart';
import 'package:inventory_pro/data/services/local_image_storage.dart';
import 'package:inventory_pro/data/services/location_service.dart';
import 'package:inventory_pro/data/services/permission_service.dart';
import 'package:inventory_pro/main.dart';
import 'package:inventory_pro/modules/auth/controllers/auth_controller.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';
import 'package:inventory_pro/modules/notifications/controllers/notification_controller.dart';
import 'package:inventory_pro/modules/sync/controllers/sync_controller.dart';
import 'package:inventory_pro/modules/transactions/controllers/stock_transaction_controller.dart';
import 'package:inventory_pro/widgets/luxury_toast.dart';

class _StubSupabaseService extends SupabaseService {
  @override
  Future<void> signOut() async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AppThemeTokens.notifier.value = AppThemes.luxuryDarkGold;
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    AppThemeTokens.notifier.value = AppThemes.luxuryDarkGold;
    Get.reset();
  });

  group('Dynamic Theme Customization', () {
    test('provides 5 distinct themes with Luxury Dark Gold as default', () {
      expect(AppThemes.all.length, 5);
      expect(AppThemes.all.map((e) => e.id).toList(), [
        AppThemeId.luxuryDarkGold,
        AppThemeId.midnightBlue,
        AppThemeId.emeraldLuxury,
        AppThemeId.cleanLight,
        AppThemeId.graphiteOrange,
      ]);

      final ctrl = ThemeController();
      expect(ctrl.currentTheme.value, AppThemeId.luxuryDarkGold);
      expect(ctrl.tokens.brightness, Brightness.dark);
      expect(AppThemes.cleanLight.brightness, Brightness.light);
    });

    test('persists theme selection across controller restarts and resetToDefault', () async {
      final ctrl = ThemeController();
      await ctrl.selectTheme(AppThemeId.midnightBlue);
      expect(ctrl.currentTheme.value, AppThemeId.midnightBlue);
      expect(AppThemeTokens.notifier.value.id, AppThemeId.midnightBlue);

      // Simulate restart by creating a new controller instance reading SharedPreferences
      final restartedCtrl = ThemeController();
      await restartedCtrl.loadSavedTheme();
      expect(restartedCtrl.currentTheme.value, AppThemeId.midnightBlue);
      expect(AppThemeTokens.notifier.value.id, AppThemeId.midnightBlue);

      // Clean Light persists
      await restartedCtrl.selectTheme(AppThemeId.cleanLight);
      final restartedLightCtrl = ThemeController();
      await restartedLightCtrl.loadSavedTheme();
      expect(restartedLightCtrl.currentTheme.value, AppThemeId.cleanLight);
      expect(restartedLightCtrl.tokens.isLight, isTrue);

      // Reset to default restores Luxury Dark Gold in memory and storage
      await restartedLightCtrl.resetToDefault();
      final restartedDefaultCtrl = ThemeController();
      await restartedDefaultCtrl.loadSavedTheme();
      expect(restartedDefaultCtrl.currentTheme.value, AppThemeId.luxuryDarkGold);
    });

    test('theme persists after AuthController logout clears account state', () async {
      final prefs = await SharedPreferences.getInstance();
      final themeCtrl = Get.put<ThemeController>(ThemeController(), permanent: true);
      await themeCtrl.selectTheme(AppThemeId.emeraldLuxury);

      // Put minimal dependencies needed by AuthController.logout
      Get.put<SupabaseService>(_StubSupabaseService(), permanent: true);
      Get.put<AuthController>(AuthController(), permanent: true);

      // Simulate logout
      await Get.find<AuthController>().logout();

      // Theme remains stored in SharedPreferences & active
      expect(
        prefs.getString(ThemeController.storageKey),
        AppThemeId.emeraldLuxury.storageKey,
      );
      expect(AppThemeTokens.notifier.value.id, AppThemeId.emeraldLuxury);
    });

    testWidgets(
      'ProfilePage Appearance Settings switches global theme live across app & Reset works cleanly',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final themeCtrl = Get.put<ThemeController>(
          ThemeController(),
          permanent: true,
        );
        Get.put<SupabaseService>(_StubSupabaseService(), permanent: true);
        Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
        Get.put<LocalImageStorage>(const LocalImageStorage(), permanent: true);
        Get.put<PermissionService>(PermissionService(), permanent: true);
        Get.put<LocationService>(LocationService(), permanent: true);
        Get.put<ImagePickerService>(ImagePickerService(), permanent: true);
        Get.put<AuthController>(AuthController(), permanent: true);
        Get.put<ItemRepository>(ItemRepository(), permanent: true);
        Get.put<ItemController>(
          ItemController(
            repository: Get.find<ItemRepository>(),
            imagePickerService: Get.find<ImagePickerService>(),
            locationService: Get.find<LocationService>(),
          ),
          permanent: true,
        );
        Get.put<NotificationRepository>(
          NotificationRepository(),
          permanent: true,
        );
        Get.put<NotificationController>(
          NotificationController(),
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
        Get.put<SyncRepository>(SyncRepository(), permanent: true);
        Get.put<SyncController>(SyncController(), permanent: true);

        await tester.pumpWidget(const MyApp());
        await tester.pump();

        // Navigate directly to ProfilePage
        Get.toNamed(Routes.profile);
        await tester.pumpAndSettle();

        expect(find.text('Pengaturan Tampilan'), findsWidgets);
        for (final theme in AppThemeId.values) {
          expect(
            find.byKey(ValueKey('theme_option_${theme.storageKey}')),
            findsOneWidget,
          );
        }

        // Default active theme is Luxury Dark Gold
        expect(find.text('Tema aktif: Luxury Dark Gold'), findsOneWidget);

        // Select Clean Light theme
        final cleanLightCard = find.byKey(
          const ValueKey('theme_option_clean_light'),
        );
        await tester.ensureVisible(cleanLightCard);
        await tester.tap(cleanLightCard);
        await tester.pumpAndSettle();

        expect(themeCtrl.currentTheme.value, AppThemeId.cleanLight);
        expect(find.text('Tema aktif: Clean Light'), findsOneWidget);

        final scaffoldContext = tester.element(find.byType(Scaffold).last);
        expect(Theme.of(scaffoldContext).brightness, Brightness.light);
        expect(
          Theme.of(scaffoldContext).scaffoldBackgroundColor,
          AppThemes.cleanLight.bgPrimary,
        );

        // Select Graphite Orange theme
        final orangeCard = find.byKey(
          const ValueKey('theme_option_graphite_orange'),
        );
        await tester.ensureVisible(orangeCard);
        await tester.tap(orangeCard);
        await tester.pumpAndSettle();
        expect(themeCtrl.currentTheme.value, AppThemeId.graphiteOrange);
        expect(find.text('Tema aktif: Graphite Orange'), findsOneWidget);
        expect(
          Theme.of(tester.element(find.byType(Scaffold).last)).brightness,
          Brightness.dark,
        );

        // Verify LuxuryToastCard adapts without error on both light/dark
        await tester.pumpWidget(
          MaterialApp(
            theme: AppThemes.buildThemeData(AppThemes.cleanLight),
            home: Scaffold(
              body: Builder(
                builder: (_) => const LuxuryToastCard(
                  type: LuxuryToastType.success,
                  title: 'Berhasil',
                  message: 'Tema diuji',
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Berhasil'), findsOneWidget);

        // Navigate back to test Reset ke Tema Default on ProfilePage
        await tester.pumpWidget(
          GetMaterialApp(
            initialRoute: Routes.profile,
            getPages: AppPages.pages,
          ),
        );
        await tester.pumpAndSettle();

        final resetBtn = find.byKey(
          const ValueKey('reset_theme_default_button'),
        );
        await tester.ensureVisible(resetBtn);
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();

        expect(themeCtrl.currentTheme.value, AppThemeId.luxuryDarkGold);
        expect(find.text('Tema aktif: Luxury Dark Gold'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
