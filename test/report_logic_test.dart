import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/models/report_model.dart';
import 'package:inventory_pro/data/models/stock_transaction_model.dart';
import 'package:inventory_pro/data/repositories/report_repository.dart';
import 'package:inventory_pro/data/services/report_pdf_service.dart';
import 'package:inventory_pro/modules/reports/controllers/report_controller.dart';
import 'package:inventory_pro/modules/reports/views/report_page.dart';

class _FakeReportRepository implements ReportRepository {
  @override
  Future<List<ItemModel>> fetchActiveItems() async => const [];

  @override
  Future<ReportFetchResult> fetchReportData({
    required ReportDateRange dateRange,
    bool includeItems = true,
    List<ItemModel>? cachedItems,
  }) async {
    return const ReportFetchResult(items: [], transactions: []);
  }

  @override
  Future<List<StockTransactionModel>> fetchTransactionsInRange(
    ReportDateRange dateRange,
  ) async => const [];
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('ReportDateRange', () {
    test('calculates consistent start and end of day for today', () {
      final ref = DateTime(2026, 12, 5, 14, 30);
      final range = ReportDateRange.fromPeriod(
        ReportPeriodType.today,
        referenceNow: ref,
      );

      expect(range.start, DateTime(2026, 12, 5, 0, 0, 0, 0));
      expect(range.end, DateTime(2026, 12, 5, 23, 59, 59, 999));
      expect(range.totalDays, 1);
    });

    test('calculates Monday to Sunday for thisWeek', () {
      // 2026-12-05 is Saturday (weekday == 6)
      final ref = DateTime(2026, 12, 5, 10, 0);
      final range = ReportDateRange.fromPeriod(
        ReportPeriodType.thisWeek,
        referenceNow: ref,
      );

      expect(range.start, DateTime(2026, 11, 30, 0, 0, 0, 0));
      expect(range.end, DateTime(2026, 12, 6, 23, 59, 59, 999));
      expect(range.totalDays, 7);
    });

    test('normalizes reversed custom dates', () {
      final range = ReportDateRange.fromPeriod(
        ReportPeriodType.custom,
        customStart: DateTime(2026, 12, 10),
        customEnd: DateTime(2026, 12, 2),
      );

      expect(range.start, DateTime(2026, 12, 2, 0, 0, 0, 0));
      expect(range.end, DateTime(2026, 12, 10, 23, 59, 59, 999));
      expect(range.totalDays, 9);
    });
  });

  group('ReportController calculations & PDF', () {
    test('computes summary, top outgoing items, and filters accurately', () async {
      final controller = ReportController(
        repository: _FakeReportRepository(),
        pdfService: ReportPdfService(),
      );

      controller.items.assignAll([
        const ItemModel(
          id: 'item-1',
          userId: 'user-1',
          name: 'Kertas A4',
          sku: 'KRT-001',
          unit: 'rim',
          stock: 3,
          minStock: 5,
        ),
        const ItemModel(
          id: 'item-2',
          userId: 'user-1',
          name: 'Tinta Hitam',
          sku: 'TNT-002',
          unit: 'botol',
          stock: 15,
          minStock: 4,
        ),
      ]);

      final now = DateTime.now();
      controller.transactions.assignAll([
        StockTransactionModel(
          id: 'tx-1',
          itemId: 'item-1',
          userId: 'user-1',
          tipe: StockTransactionType.inType,
          jumlah: 20,
          tanggal: now,
          itemName: 'Kertas A4',
          itemSku: 'KRT-001',
          itemUnit: 'rim',
        ),
        StockTransactionModel(
          id: 'tx-2',
          itemId: 'item-1',
          userId: 'user-1',
          tipe: StockTransactionType.outType,
          jumlah: 7,
          tanggal: now,
          itemName: 'Kertas A4',
          itemSku: 'KRT-001',
          itemUnit: 'rim',
        ),
        StockTransactionModel(
          id: 'tx-3',
          itemId: 'item-2',
          userId: 'user-1',
          tipe: StockTransactionType.outType,
          jumlah: 12,
          tanggal: now,
          itemName: 'Tinta Hitam',
          itemSku: 'TNT-002',
          itemUnit: 'botol',
        ),
      ]);

      final summary = controller.summary;
      expect(summary.totalStockIn, 20);
      expect(summary.totalStockOut, 19);
      expect(summary.inTransactionCount, 1);
      expect(summary.outTransactionCount, 2);
      expect(summary.totalItemTypes, 2);
      expect(summary.lowStockItemCount, 1);

      final topOut = controller.topOutgoingItems;
      expect(topOut.length, 2);
      expect(topOut.first.itemId, 'item-2');
      expect(topOut.first.totalOut, 12);

      controller.selectedTypeFilter.value = StockTransactionType.outType;
      controller.searchQuery.value = 'KRT';
      expect(controller.filteredTransactions.length, 1);
      expect(controller.filteredTransactions.first.id, 'tx-2');

      final pdfBytes = await ReportPdfService().buildPdfBytes(
        dateRange: controller.activeDateRange,
        summary: summary,
        chartBuckets: controller.chartBuckets,
        topOutgoingItems: topOut,
        transactions: controller.filteredTransactions,
        items: controller.items.toList(),
        generatedBy: 'manager@inventorypro.id',
      );
      expect(pdfBytes.isNotEmpty, isTrue);
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');

      // Uji multi-halaman otomatis dengan 45 transaksi tanpa overflow atau terpotong.
      final manyTransactions = List.generate(
        45,
        (i) => StockTransactionModel(
          id: 'tx-bulk-$i',
          itemId: i.isEven ? 'item-1' : 'item-2',
          userId: 'user-1',
          tipe: i % 3 == 0
              ? StockTransactionType.inType
              : StockTransactionType.outType,
          jumlah: (i + 1) * 2,
          tanggal: now.subtract(Duration(hours: i)),
          catatan: 'Mutasi batch ke-$i untuk audit gudang',
          itemName: i.isEven ? 'Kertas A4' : 'Tinta Hitam',
          itemSku: i.isEven ? 'KRT-001' : 'TNT-002',
          itemUnit: i.isEven ? 'rim' : 'botol',
        ),
      );
      final multiPageBytes = await ReportPdfService().buildPdfBytes(
        dateRange: controller.activeDateRange,
        summary: summary,
        chartBuckets: controller.chartBuckets,
        topOutgoingItems: topOut,
        transactions: manyTransactions,
        items: controller.items.toList(),
        generatedBy: 'manager@inventorypro.id',
      );
      expect(multiPageBytes.length, greaterThan(pdfBytes.length));
      expect(String.fromCharCodes(multiPageBytes.take(4)), '%PDF');
    });

    testWidgets(
      'ReportPage renders Luxury Dark Gold analytics, charts, and tables cleanly',
      (WidgetTester tester) async {
        Get.reset();
        Get.testMode = true;
        addTearDown(Get.reset);

        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = Get.put<ReportController>(
          ReportController(
            repository: _FakeReportRepository(),
            pdfService: ReportPdfService(),
          ),
        );

        controller.items.assignAll([
          const ItemModel(
            id: 'item-1',
            userId: 'user-1',
            categoryName: 'ATK',
            name: 'Kertas A4',
            sku: 'KRT-001',
            unit: 'rim',
            stock: 3,
            minStock: 5,
            rackLocation: 'Rak A-01',
          ),
          const ItemModel(
            id: 'item-2',
            userId: 'user-1',
            categoryName: 'Tinta',
            name: 'Tinta Hitam',
            sku: 'TNT-002',
            unit: 'botol',
            stock: 0,
            minStock: 4,
            rackLocation: 'Rak B-02',
          ),
        ]);

        final now = DateTime.now();
        controller.transactions.assignAll([
          StockTransactionModel(
            id: 'tx-1',
            itemId: 'item-1',
            userId: 'user-1',
            tipe: StockTransactionType.inType,
            jumlah: 20,
            tanggal: now,
            userName: 'Alfin',
            itemName: 'Kertas A4',
            itemSku: 'KRT-001',
            itemUnit: 'rim',
          ),
          StockTransactionModel(
            id: 'tx-2',
            itemId: 'item-2',
            userId: 'user-1',
            tipe: StockTransactionType.outType,
            jumlah: 5,
            tanggal: now,
            userName: 'Alfin',
            itemName: 'Tinta Hitam',
            itemSku: 'TNT-002',
            itemUnit: 'botol',
          ),
        ]);

        await tester.pumpWidget(const GetMaterialApp(home: ReportPage()));
        await tester.pumpAndSettle();

        expect(find.text('Laporan Inventory'), findsWidgets);
        expect(find.text('Export PDF'), findsOneWidget);
        expect(find.text('Total Jenis Barang'), findsOneWidget);
        expect(find.text('Total Stok'), findsOneWidget);
        expect(find.text('Grafik Barang Masuk & Keluar'), findsOneWidget);
        expect(find.text('Distribusi Kategori Barang'), findsOneWidget);
        expect(find.text('Grafik Kondisi Stok'), findsOneWidget);
        expect(find.text('Laporan Riwayat Transaksi'), findsOneWidget);
        expect(find.text('Laporan Kondisi Stok Barang'), findsOneWidget);

        // Buka dialog Rentang Khusus pada desktop dan pilih preset 7 Hari Terakhir
        await tester.tap(find.text('Rentang Khusus'));
        await tester.pumpAndSettle();
        expect(find.text('Rentang Tanggal Khusus'), findsOneWidget);
        expect(find.text('Tanggal Mulai'), findsOneWidget);
        expect(find.text('Tanggal Akhir'), findsOneWidget);

        await tester.tap(find.text('7 Hari Terakhir'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan Rentang'));
        await tester.pumpAndSettle();
        expect(controller.selectedPeriod.value, ReportPeriodType.custom);
        expect(tester.takeException(), isNull);

        // Verify responsive mobile layout and Rentang Khusus dialog render without overflow
        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpAndSettle();
        expect(find.text('Laporan Inventory'), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Ubah Tanggal'));
        await tester.pumpAndSettle();
        expect(find.text('Rentang Tanggal Khusus'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
      },
    );
  });
}
