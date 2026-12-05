import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:inventory_pro/app/middlewares/auth_middleware.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/data/local/local_inventory_store.dart';
import 'package:inventory_pro/data/local/web_local_store.dart';
import 'package:inventory_pro/data/models/sync_models.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/repositories/stock_transaction_repository.dart';
import 'package:inventory_pro/data/repositories/sync_repository.dart';
import 'package:inventory_pro/data/services/connectivity_service.dart';
import 'package:inventory_pro/data/services/image_picker_service.dart';
import 'package:inventory_pro/modules/auth/controllers/auth_controller.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';
import 'package:inventory_pro/modules/profile/views/profile_page.dart';
import 'package:inventory_pro/modules/sync/controllers/sync_controller.dart';
import 'package:inventory_pro/modules/transactions/controllers/stock_transaction_controller.dart';

class _MockAuthSupabaseService extends SupabaseService {
  _MockAuthSupabaseService({this.user});

  User? user;

  @override
  User? get currentUser => user;

  @override
  bool get isAuthenticated => user != null;
}

class _AlwaysOnlineDriver implements ConnectivityDriver {
  @override
  Future<bool> checkIsOnline() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}

class _CountingSyncRepository extends SyncRepository {
  _CountingSyncRepository({
    required super.supabaseService,
    required super.localStore,
    required super.itemRepository,
    required super.transactionRepository,
  });

  int syncCalls = 0;

  @override
  Future<SyncRunResult> syncAll({bool joinIfRunning = false}) async {
    syncCalls++;
    return SyncRunResult(
      phase: SyncStatePhase.success,
      successCount: 2,
      failedCount: 0,
      pulledCount: 1,
      uploadedPhotosCount: 1,
      conflicts: const [],
      errors: const [],
      finishedAt: DateTime.now(),
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  test('AuthMiddleware protects routes when unauthenticated and GuestMiddleware redirects logged-in users', () {
    final supabase = _MockAuthSupabaseService(user: null);
    Get.put<SupabaseService>(supabase, permanent: true);
    final authController = Get.put<AuthController>(
      AuthController(),
      permanent: true,
    );

    final authMiddleware = AuthMiddleware(enforceInTestMode: true);
    final guestMiddleware = GuestMiddleware(enforceInTestMode: true);

    // Belum login -> akses /dashboard diarahkan ke /login
    expect(authMiddleware.redirect(Routes.dashboard)?.name, Routes.login);
    expect(guestMiddleware.redirect(Routes.login), isNull);

    // Sudah login -> /dashboard diizinkan, /login diarahkan ke /dashboard
    const mockUser = User(
      id: 'user-auth-1',
      appMetadata: {},
      userMetadata: {'full_name': 'Admin Gudang'},
      aud: 'authenticated',
      email: 'admin@inventorypro.id',
      createdAt: '2026-01-01T00:00:00Z',
    );
    authController.currentUser.value = mockUser;
    supabase.user = mockUser;

    expect(authMiddleware.redirect(Routes.dashboard), isNull);
    expect(guestMiddleware.redirect(Routes.login)?.name, Routes.dashboard);
  });

  testWidgets('ProfilePage displays sync status, pending counts, conflicts, and triggers manual sync', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const mockUser = User(
      id: 'user-profile-1',
      appMetadata: {},
      userMetadata: {'full_name': 'Alfin Nur'},
      aud: 'authenticated',
      email: 'alfin@inventorypro.id',
      createdAt: '2026-01-01T00:00:00Z',
    );

    final supabase = _MockAuthSupabaseService(user: mockUser);
    final localStore = WebLocalInventoryStore();
    await localStore.initialize();

    // Tambahkan 1 konflik dan 1 kategori pending di store lokal
    await localStore.addConflict(
      SyncConflictModel(
        id: 'conf-1',
        userId: mockUser.id,
        entityType: 'item',
        entityId: 'item-99',
        entityLabel: 'Kabel LAN (AKS-01)',
        conflictType: 'newer_remote_item',
        resolution: 'remote_wins',
        message: 'Data server lebih baru dipertahankan.',
        resolved: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );

    Get.put<SupabaseService>(supabase, permanent: true);
    Get.put<LocalInventoryStore>(localStore, permanent: true);
    Get.put<ImagePickerService>(ImagePickerService(), permanent: true);
    final authCtrl = Get.put<AuthController>(AuthController(), permanent: true);
    authCtrl.currentUser.value = mockUser;

    final itemRepo = Get.put<ItemRepository>(
      ItemRepository(supabaseService: supabase, localStore: localStore),
      permanent: true,
    );
    await itemRepo.createCategory(name: 'Aksesoris', userId: mockUser.id);

    Get.put<ItemController>(
      ItemController(repository: itemRepo),
      permanent: true,
    );
    final txRepo = Get.put<StockTransactionRepository>(
      StockTransactionRepository(
        supabaseService: supabase,
        localStore: localStore,
      ),
      permanent: true,
    );
    Get.put<StockTransactionController>(
      StockTransactionController(repository: txRepo),
      permanent: true,
    );

    final connService = Get.put<ConnectivityService>(
      ConnectivityService(driver: _AlwaysOnlineDriver()),
      permanent: true,
    );
    await connService.initialize();

    final countingSyncRepo = _CountingSyncRepository(
      supabaseService: supabase,
      localStore: localStore,
      itemRepository: itemRepo,
      transactionRepository: txRepo,
    );
    Get.put<SyncRepository>(countingSyncRepo, permanent: true);

    final syncCtrl = Get.put<SyncController>(
      SyncController(
        syncRepository: countingSyncRepo,
        connectivityService: connService,
        supabaseService: supabase,
      ),
      permanent: true,
    );
    await syncCtrl.refreshPendingStatus(userId: mockUser.id);

    await tester.pumpWidget(const GetMaterialApp(home: ProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('Profil & Pengaturan'), findsOneWidget);
    expect(find.text('Alfin Nur'), findsOneWidget);
    expect(find.text('alfin@inventorypro.id'), findsOneWidget);
    expect(find.text('1 data'), findsOneWidget);
    expect(find.text('Kabel LAN (AKS-01)'), findsOneWidget);
    expect(find.text('Sinkronisasi Sekarang'), findsOneWidget);

    final initialCalls = countingSyncRepo.syncCalls;
    await tester.tap(find.text('Sinkronisasi Sekarang'));
    await tester.pumpAndSettle();

    expect(countingSyncRepo.syncCalls, initialCalls + 1);
    expect(find.text('Tersinkron'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
  });
}
