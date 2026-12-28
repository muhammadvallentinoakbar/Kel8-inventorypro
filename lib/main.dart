import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/local/local_inventory_store.dart';
import 'data/local/local_store_factory.dart';
import 'data/remote/supabase_service.dart';
import 'data/repositories/item_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/stock_transaction_repository.dart';
import 'data/repositories/sync_repository.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/image_picker_service.dart';
import 'data/services/local_image_storage.dart';
import 'data/services/location_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/permission_service.dart';
import 'modules/auth/controllers/auth_controller.dart';
import 'modules/items/controllers/item_controller.dart';
import 'modules/notifications/controllers/notification_controller.dart';
import 'modules/sync/controllers/sync_controller.dart';
import 'modules/transactions/controllers/stock_transaction_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeDependencies();
  runApp(const MyApp());
}

Future<void> _initializeDependencies() async {
  await initializeDateFormatting('id_ID', null);
  if (!Get.isRegistered<ThemeController>()) {
    final themeCtrl = Get.put<ThemeController>(
      ThemeController(),
      permanent: true,
    );
    await themeCtrl.loadSavedTheme();
  }
  await SupabaseService.initializeOnce();
  if (!Get.isRegistered<SupabaseService>()) {
    Get.put<SupabaseService>(SupabaseService(), permanent: true);
  }

  final localStore = createDefaultLocalInventoryStore();
  await localStore.initialize();
  if (!Get.isRegistered<LocalInventoryStore>()) {
    Get.put<LocalInventoryStore>(localStore, permanent: true);
  }
  if (!Get.isRegistered<LocalImageStorage>()) {
    Get.put<LocalImageStorage>(const LocalImageStorage(), permanent: true);
  }
  if (!Get.isRegistered<ConnectivityService>()) {
    final connectivityService = Get.put<ConnectivityService>(
      ConnectivityService(),
      permanent: true,
    );
    await connectivityService.initialize();
  }

  if (!Get.isRegistered<AuthController>()) {
    Get.put<AuthController>(AuthController(), permanent: true);
  }
  if (!Get.isRegistered<PermissionService>()) {
    Get.put<PermissionService>(PermissionService(), permanent: true);
  }
  if (!Get.isRegistered<ImagePickerService>()) {
    Get.put<ImagePickerService>(
      ImagePickerService(permissionService: Get.find<PermissionService>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<LocationService>()) {
    Get.put<LocationService>(
      LocationService(permissionService: Get.find<PermissionService>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<ItemRepository>()) {
    Get.put<ItemRepository>(
      ItemRepository(
        localStore: localStore,
        localImageStorage: Get.find<LocalImageStorage>(),
      ),
      permanent: true,
    );
  }
  if (!Get.isRegistered<NotificationRepository>()) {
    Get.put<NotificationRepository>(NotificationRepository(), permanent: true);
  }
  if (!Get.isRegistered<NotificationService>()) {
    final notificationService = Get.put<NotificationService>(
      NotificationService(),
      permanent: true,
    );
    await notificationService.initialize();
  }
  if (!Get.isRegistered<NotificationController>()) {
    Get.put<NotificationController>(NotificationController(), permanent: true);
  }
  if (!Get.isRegistered<ItemController>()) {
    Get.put<ItemController>(ItemController(), permanent: true);
  }
  if (!Get.isRegistered<StockTransactionRepository>()) {
    Get.put<StockTransactionRepository>(
      StockTransactionRepository(localStore: localStore),
      permanent: true,
    );
  }
  if (!Get.isRegistered<StockTransactionController>()) {
    Get.put<StockTransactionController>(
      StockTransactionController(),
      permanent: true,
    );
  }
  if (!Get.isRegistered<SyncRepository>()) {
    Get.put<SyncRepository>(
      SyncRepository(
        localStore: localStore,
        itemRepository: Get.find<ItemRepository>(),
        transactionRepository: Get.find<StockTransactionRepository>(),
        localImageStorage: Get.find<LocalImageStorage>(),
      ),
      permanent: true,
    );
  }
  if (!Get.isRegistered<SyncController>()) {
    Get.put<SyncController>(SyncController(), permanent: true);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  String get _initialRoute {
    if (Get.isRegistered<SupabaseService>() &&
        SupabaseService.to.isAuthenticated) {
      return Routes.dashboard;
    }
    return Routes.login;
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeTokens>(
      valueListenable: AppThemeTokens.notifier,
      builder: (context, tokens, _) {
        final themeData = AppThemes.buildThemeData(tokens);
        return GetMaterialApp(
          title: 'InventoryPro',
          debugShowCheckedModeBanner: false,
          theme: themeData,
          builder: (context, child) => AnimatedTheme(
            data: themeData,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: child ?? const SizedBox.shrink(),
          ),
          initialRoute: _initialRoute,
          getPages: AppPages.pages,
        );
      },
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has
      // changed in this State, which causes it to rerun the build method below
      // so that the display can reflect the updated values. If we changed
      // _counter without calling setState(), then the build method would not be
      // called again, and so nothing would appear to happen.
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        // Center is a layout widget. It takes a single child and positions it
        // in the middle of the parent.
        child: Column(
          // Column is also a layout widget. It takes a list of children and
          // arranges them vertically. By default, it sizes itself to fit its
          // children horizontally, and tries to be as tall as its parent.
          //
          // Column has various properties to control how it sizes itself and
          // how it positions its children. Here we use mainAxisAlignment to
          // center the children vertically; the main axis here is the vertical
          // axis because Columns are vertical (the cross axis would be
          // horizontal).
          //
          // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
          // action in the IDE, or press "p" in the console), to see the
          // wireframe for each widget.
          mainAxisAlignment: .center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
