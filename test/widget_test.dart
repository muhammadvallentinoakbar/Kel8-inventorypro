import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:inventory_pro/app/routes/app_pages.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/main.dart';
import 'package:inventory_pro/modules/auth/controllers/auth_controller.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<SupabaseService>(SupabaseService(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<ItemRepository>(ItemRepository(), permanent: true);
    Get.put<ItemController>(ItemController(), permanent: true);
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('Counter increments smoke test on existing MyHomePage', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: MyHomePage(title: 'Flutter Demo Home Page')),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('Login validation and navigation to Register page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.login, getPages: AppPages.pages),
    );

    expect(find.text('InventoryPro'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    // Submit empty login form -> shows validation errors
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);

    // Navigate to Register page
    await tester.tap(find.text('Daftar di sini'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun InventoryPro'), findsOneWidget);

    // Submit empty register form -> shows all 4 validation errors
    await tester.tap(find.text('Daftar'));
    await tester.pump();

    expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
    expect(find.text('Konfirmasi password wajib diisi.'), findsOneWidget);
  });

  testWidgets('ItemListPage empty state and ItemFormPage validation', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.items, getPages: AppPages.pages),
    );

    expect(find.text('Daftar Barang'), findsOneWidget);
    expect(find.text('Belum ada barang'), findsOneWidget);

    await tester.tap(find.text('Tambah Barang').first);
    await tester.pumpAndSettle();

    expect(find.text('Tambah Barang'), findsOneWidget);

    await tester.tap(find.text('Simpan Barang'));
    await tester.pump();

    expect(find.text('Nama barang wajib diisi.'), findsOneWidget);
    expect(find.text('SKU atau kode barang wajib diisi.'), findsOneWidget);
    expect(find.text('Satuan wajib diisi.'), findsOneWidget);
  });

  testWidgets('Wide desktop layout renders InventoryPro showcase on LoginPage', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.login, getPages: AppPages.pages),
    );

    expect(find.text('InventoryPro'), findsOneWidget);
    expect(find.text('Pelacakan SKU & Rak'), findsOneWidget);
    expect(find.text('Selamat Datang'), findsOneWidget);
  });

  testWidgets('DashboardPage renders cleanly on mobile and wide desktop', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.dashboard, getPages: AppPages.pages),
    );

    expect(find.text('Dashboard InventoryPro'), findsOneWidget);
    expect(find.text('Ringkasan Stok Barang'), findsOneWidget);
    expect(find.text('Total Produk'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1200, 900));
    await tester.pumpAndSettle();

    expect(find.text('Perlu Perhatian Stok'), findsOneWidget);
    expect(find.text('Manajemen Barang'), findsOneWidget);
  });
}
