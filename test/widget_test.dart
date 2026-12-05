import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:inventory_pro/app/routes/app_pages.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/services/image_picker_service.dart';
import 'package:inventory_pro/main.dart';
import 'package:inventory_pro/modules/auth/controllers/auth_controller.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<SupabaseService>(SupabaseService(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<ImagePickerService>(ImagePickerService(), permanent: true);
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
    expect(find.text('Barang Terbaru'), findsOneWidget);
    expect(find.text('Manajemen Barang'), findsOneWidget);
  });

  test('ImagePickerService validates file type and max 5 MB size', () {
    final service = ImagePickerService();

    // Valid PNG header
    final pngBytes = Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
    ]);
    final valid = service.validateImageBytes(
      bytes: pngBytes,
      fileName: 'produk.png',
    );
    expect(valid.mimeType, 'image/png');

    // Invalid file content
    expect(
      () => service.validateImageBytes(
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
        fileName: 'dokumen.pdf',
      ),
      throwsA(isA<ImageSelectionException>()),
    );

    // Oversized file (> 5 MB)
    final oversized = Uint8List(ImagePickerService.maxFileSizeBytes + 1);
    oversized[0] = 0xFF;
    oversized[1] = 0xD8;
    oversized[2] = 0xFF;
    expect(
      () =>
          service.validateImageBytes(bytes: oversized, fileName: 'besar.jpg'),
      throwsA(isA<ImageSelectionException>()),
    );
  });

  test('ItemRepository validates URLs and extracts storage paths', () {
    expect(
      ItemRepository.isValidImageUrl(
        'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/123_foto.jpg',
      ),
      isTrue,
    );
    expect(ItemRepository.isValidImageUrl('not-a-url'), isFalse);
    expect(
      ItemRepository.extractStoragePath(
        'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/123_foto.jpg',
      ),
      'user-1/123_foto.jpg',
    );
  });

  testWidgets('ItemFormPage shows photo controls in add mode', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.itemForm, getPages: AppPages.pages),
    );
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
  });

  testWidgets('ItemList, ItemDetail, and ItemForm edit mode show photo UI', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const existingItem = ItemModel(
      id: 'item-1',
      userId: 'user-1',
      name: 'Scanner Barcode',
      sku: 'ELK-001',
      unit: 'unit',
      stock: 10,
      minStock: 2,
      imageUrl:
          'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/sample.jpg',
    );
    Get.find<ItemController>().items.add(existingItem);

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.items, getPages: AppPages.pages),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scanner Barcode'), findsOneWidget);

    await tester.tap(find.text('Scanner Barcode'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Barang'), findsOneWidget);

    await tester.tap(find.text('Edit Barang'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Barang'), findsOneWidget);
    expect(find.text('Ganti Foto'), findsOneWidget);
    expect(find.text('Hapus Foto'), findsOneWidget);
  });
}
