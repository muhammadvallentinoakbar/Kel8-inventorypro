import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/models/report_model.dart';
import 'package:inventory_pro/data/models/stock_transaction_model.dart';
import 'package:inventory_pro/data/repositories/report_repository.dart';
import 'package:inventory_pro/data/services/report_pdf_service.dart';
import 'package:inventory_pro/modules/reports/controllers/report_controller.dart';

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
      );
      expect(pdfBytes.isNotEmpty, isTrue);
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
    });
  });
}
