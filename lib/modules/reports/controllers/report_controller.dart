import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/item_model.dart';
import '../../../data/models/report_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../data/remote/supabase_service.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../data/services/report_pdf_service.dart';

/// Controller GetX untuk fitur Laporan InventoryPro:
/// mengelola filter periode, pengambilan data dari Supabase, perhitungan
/// ringkasan, grafik batang, barang paling sering keluar, riwayat, dan ekspor PDF.
class ReportController extends GetxController {
  ReportController({
    ReportRepository? repository,
    ReportPdfService? pdfService,
  }) : _repository = repository ?? Get.find<ReportRepository>(),
       _pdfService = pdfService ?? Get.find<ReportPdfService>();

  final ReportRepository _repository;
  final ReportPdfService _pdfService;

  final Rx<ReportPeriodType> selectedPeriod = ReportPeriodType.thisMonth.obs;
  final Rxn<DateTime> customStartDate = Rxn<DateTime>();
  final Rxn<DateTime> customEndDate = Rxn<DateTime>();

  final Rxn<StockTransactionType> selectedTypeFilter =
      Rxn<StockTransactionType>();
  final RxString searchQuery = ''.obs;

  final RxList<ItemModel> items = <ItemModel>[].obs;
  final RxList<StockTransactionModel> transactions =
      <StockTransactionModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isExportingPdf = false.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    if (SupabaseService.isInitialized &&
        Get.isRegistered<SupabaseService>() &&
        SupabaseService.to.isAuthenticated) {
      loadReport(forceRefreshItems: true);
    }
  }

  /// Rentang tanggal aktif berdasarkan periode yang dipilih.
  ReportDateRange get activeDateRange => ReportDateRange.fromPeriod(
    selectedPeriod.value,
    customStart: customStartDate.value,
    customEnd: customEndDate.value,
  );

  /// Ringkasan metrik laporan untuk periode terpilih.
  ReportSummary get summary {
    int totalIn = 0;
    int totalOut = 0;
    int inCount = 0;
    int outCount = 0;

    for (final tx in transactions) {
      if (tx.jumlah <= 0) continue;
      if (tx.tipe == StockTransactionType.inType) {
        totalIn += tx.jumlah;
        inCount++;
      } else {
        totalOut += tx.jumlah;
        outCount++;
      }
    }

    final lowStockCount = items.where((item) => item.isLowStock).length;

    return ReportSummary(
      totalStockIn: totalIn,
      totalStockOut: totalOut,
      inTransactionCount: inCount,
      outTransactionCount: outCount,
      totalItemTypes: items.length,
      lowStockItemCount: lowStockCount,
    );
  }

  /// Data bucket grafik batang stok masuk vs keluar sesuai periode aktif.
  List<ReportChartBucket> get chartBuckets {
    if (transactions.isEmpty) return const [];

    final range = activeDateRange;
    final totalDays = range.totalDays;

    if (totalDays <= 1) {
      return _buildFourHourBuckets(range.start);
    }
    if (totalDays <= 14) {
      return _buildDailyBuckets(range);
    }
    if (totalDays <= 62) {
      return _buildWeeklyBuckets(range);
    }
    return _buildMonthlyBuckets(range);
  }

  List<ReportChartBucket> _buildFourHourBuckets(DateTime dayStart) {
    final labels = ['00-04', '04-08', '08-12', '12-16', '16-20', '20-24'];
    final inSums = List<int>.filled(6, 0);
    final outSums = List<int>.filled(6, 0);

    for (final tx in transactions) {
      if (tx.jumlah <= 0) continue;
      final local = tx.tanggal.toLocal();
      final idx = (local.hour ~/ 4).clamp(0, 5);
      if (tx.isStockIn) {
        inSums[idx] += tx.jumlah;
      } else {
        outSums[idx] += tx.jumlah;
      }
    }

    final dateText = DateFormat('dd MMM', 'id_ID').format(dayStart);
    return List.generate(6, (i) {
      return ReportChartBucket(
        label: labels[i],
        tooltipLabel: '$dateText (${labels[i]} WIB)',
        stockIn: inSums[i],
        stockOut: outSums[i],
      );
    });
  }

  List<ReportChartBucket> _buildDailyBuckets(ReportDateRange range) {
    final days = range.totalDays;
    final isWeekView = range.type == ReportPeriodType.thisWeek;
    final shortDayFormat = DateFormat('EEE', 'id_ID');
    final shortDateFormat = DateFormat('dd/MM');
    final fullDateFormat = DateFormat('dd MMM yyyy', 'id_ID');

    final inMap = <String, int>{};
    final outMap = <String, int>{};

    for (final tx in transactions) {
      if (tx.jumlah <= 0) continue;
      final local = tx.tanggal.toLocal();
      final key = '${local.year}-${local.month}-${local.day}';
      if (tx.isStockIn) {
        inMap[key] = (inMap[key] ?? 0) + tx.jumlah;
      } else {
        outMap[key] = (outMap[key] ?? 0) + tx.jumlah;
      }
    }

    final baseDay = DateTime(
      range.start.year,
      range.start.month,
      range.start.day,
    );
    return List.generate(days, (i) {
      final date = baseDay.add(Duration(days: i));
      final key = '${date.year}-${date.month}-${date.day}';
      return ReportChartBucket(
        label: isWeekView
            ? shortDayFormat.format(date)
            : shortDateFormat.format(date),
        tooltipLabel: fullDateFormat.format(date),
        stockIn: inMap[key] ?? 0,
        stockOut: outMap[key] ?? 0,
      );
    });
  }

  List<ReportChartBucket> _buildWeeklyBuckets(ReportDateRange range) {
    final startDay = DateTime(
      range.start.year,
      range.start.month,
      range.start.day,
    );
    final endDay = DateTime(range.end.year, range.end.month, range.end.day);
    final df = DateFormat('dd MMM', 'id_ID');

    final buckets = <ReportChartBucket>[];
    var cursor = startDay;
    var weekIndex = 1;

    while (!cursor.isAfter(endDay)) {
      final potentialEnd = cursor.add(const Duration(days: 6));
      final bucketEnd = potentialEnd.isAfter(endDay) ? endDay : potentialEnd;

      int inSum = 0;
      int outSum = 0;
      for (final tx in transactions) {
        if (tx.jumlah <= 0) continue;
        final local = tx.tanggal.toLocal();
        final txDay = DateTime(local.year, local.month, local.day);
        if (!txDay.isBefore(cursor) && !txDay.isAfter(bucketEnd)) {
          if (tx.isStockIn) {
            inSum += tx.jumlah;
          } else {
            outSum += tx.jumlah;
          }
        }
      }

      buckets.add(
        ReportChartBucket(
          label: 'Mg $weekIndex',
          tooltipLabel: '${df.format(cursor)} - ${df.format(bucketEnd)}',
          stockIn: inSum,
          stockOut: outSum,
        ),
      );

      cursor = bucketEnd.add(const Duration(days: 1));
      weekIndex++;
    }

    return buckets;
  }

  List<ReportChartBucket> _buildMonthlyBuckets(ReportDateRange range) {
    final multiYear = range.start.year != range.end.year;
    final labelFormat = DateFormat(multiYear ? 'MMM yy' : 'MMM', 'id_ID');
    final tooltipFormat = DateFormat('MMMM yyyy', 'id_ID');

    final inMap = <String, int>{};
    final outMap = <String, int>{};

    for (final tx in transactions) {
      if (tx.jumlah <= 0) continue;
      final local = tx.tanggal.toLocal();
      final key = '${local.year}-${local.month}';
      if (tx.isStockIn) {
        inMap[key] = (inMap[key] ?? 0) + tx.jumlah;
      } else {
        outMap[key] = (outMap[key] ?? 0) + tx.jumlah;
      }
    }

    final buckets = <ReportChartBucket>[];
    var cursor = DateTime(range.start.year, range.start.month, 1);
    final endMonth = DateTime(range.end.year, range.end.month, 1);

    while (!cursor.isAfter(endMonth)) {
      final key = '${cursor.year}-${cursor.month}';
      buckets.add(
        ReportChartBucket(
          label: labelFormat.format(cursor),
          tooltipLabel: tooltipFormat.format(cursor),
          stockIn: inMap[key] ?? 0,
          stockOut: outMap[key] ?? 0,
        ),
      );
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }

    return buckets;
  }

  /// Daftar barang yang paling sering mengalami transaksi stok keluar (OUT)
  /// pada periode terpilih, diurutkan dari total jumlah keluar terbanyak.
  List<TopOutgoingItem> get topOutgoingItems {
    final itemLookup = {for (final item in items) item.id: item};
    final grouped = <String, _OutgoingAccumulator>{};

    for (final tx in transactions) {
      if (tx.tipe != StockTransactionType.outType || tx.jumlah <= 0) continue;

      final fallbackItem = itemLookup[tx.itemId];
      final existing = grouped[tx.itemId];
      if (existing == null) {
        grouped[tx.itemId] = _OutgoingAccumulator(
          itemId: tx.itemId,
          itemName: tx.itemName ?? fallbackItem?.name ?? 'Barang',
          sku: tx.itemSku ?? fallbackItem?.sku ?? '-',
          unit: tx.itemUnit ?? fallbackItem?.unit ?? 'pcs',
          imageUrl: tx.itemImageUrl ?? fallbackItem?.imageUrl,
          totalOut: tx.jumlah,
          transactionCount: 1,
        );
      } else {
        existing.totalOut += tx.jumlah;
        existing.transactionCount += 1;
      }
    }

    final result = grouped.values
        .map(
          (acc) => TopOutgoingItem(
            itemId: acc.itemId,
            itemName: acc.itemName,
            sku: acc.sku,
            unit: acc.unit,
            imageUrl: acc.imageUrl,
            totalOut: acc.totalOut,
            transactionCount: acc.transactionCount,
          ),
        )
        .toList();

    result.sort((a, b) {
      final qtyCmp = b.totalOut.compareTo(a.totalOut);
      if (qtyCmp != 0) return qtyCmp;
      return b.transactionCount.compareTo(a.transactionCount);
    });

    return result;
  }

  /// Riwayat transaksi pada periode aktif setelah filter jenis (IN/OUT)
  /// dan pencarian nama barang / SKU.
  List<StockTransactionModel> get filteredTransactions {
    final typeFilter = selectedTypeFilter.value;
    final query = searchQuery.value.trim().toLowerCase();

    final list = transactions.where((tx) {
      if (typeFilter != null && tx.tipe != typeFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final name = (tx.itemName ?? '').toLowerCase();
        final sku = (tx.itemSku ?? '').toLowerCase();
        if (!name.contains(query) && !sku.contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();

    list.sort((a, b) {
      final dateCmp = b.tanggal.compareTo(a.tanggal);
      if (dateCmp != 0) return dateCmp;
      final aCreated = a.createdAt ?? a.tanggal;
      final bCreated = b.createdAt ?? b.tanggal;
      return bCreated.compareTo(aCreated);
    });

    return list;
  }

  /// Memuat data laporan dari Supabase untuk periode aktif.
  Future<void> loadReport({bool forceRefreshItems = false}) async {
    if (isLoading.value) return;
    if (!SupabaseService.isInitialized ||
        !Get.isRegistered<SupabaseService>() ||
        !SupabaseService.to.isAuthenticated) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    try {
      final result = await _repository.fetchReportData(
        dateRange: activeDateRange,
        includeItems: forceRefreshItems || items.isEmpty,
        cachedItems: items.toList(),
      );
      items.assignAll(result.items);
      transactions.assignAll(result.transactions);
    } catch (e) {
      final message = _mapError(e);
      errorMessage.value = message;
      _showMessage(
        title: 'Gagal Memuat Laporan',
        message: message,
        isError: true,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Mengubah periode laporan dan memuat ulang transaksi sesuai rentang baru.
  Future<void> selectPeriod(ReportPeriodType period) async {
    if (selectedPeriod.value == period &&
        period != ReportPeriodType.custom) {
      return;
    }
    selectedPeriod.value = period;
    await loadReport(forceRefreshItems: false);
  }

  /// Mengatur rentang tanggal khusus dan memuat ulang transaksi.
  Future<void> setCustomDateRange(DateTime start, DateTime end) async {
    customStartDate.value = start;
    customEndDate.value = end;
    selectedPeriod.value = ReportPeriodType.custom;
    await loadReport(forceRefreshItems: false);
  }

  /// Menyegarkan seluruh data barang dan transaksi dari Supabase.
  Future<void> refreshReport() async {
    await loadReport(forceRefreshItems: true);
  }

  /// Mengekspor laporan periode dan filter aktif ke dokumen PDF.
  Future<void> exportPdf() async {
    if (isExportingPdf.value) return;
    isExportingPdf.value = true;

    try {
      final userEmail = SupabaseService.to.currentUser?.email;
      final exportResult = await _pdfService.exportReportPdf(
        dateRange: activeDateRange,
        summary: summary,
        chartBuckets: chartBuckets,
        topOutgoingItems: topOutgoingItems,
        transactions: filteredTransactions,
        activeTypeFilter: selectedTypeFilter.value,
        searchQuery: searchQuery.value,
        generatedBy: userEmail,
      );

      _showMessage(
        title: 'Ekspor PDF Berhasil',
        message: exportResult,
        isError: false,
      );
    } catch (e) {
      _showMessage(
        title: 'Gagal Ekspor PDF',
        message: 'Terjadi kesalahan saat membuat PDF: $e',
        isError: true,
      );
    } finally {
      isExportingPdf.value = false;
    }
  }

  String _mapError(Object error) {
    if (error is PostgrestException) {
      return 'Gagal mengambil data laporan: ${error.message}';
    }
    if (error is StateError) {
      return error.message;
    }
    return 'Terjadi kesalahan saat memuat laporan. Silakan coba lagi.';
  }

  void _showMessage({
    required String title,
    required String message,
    required bool isError,
  }) {
    if (Get.testMode) return;
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: isError
          ? const Color(0xFF991B1B)
          : const Color(0xFF065F46),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }
}

class _OutgoingAccumulator {
  _OutgoingAccumulator({
    required this.itemId,
    required this.itemName,
    required this.sku,
    required this.unit,
    this.imageUrl,
    required this.totalOut,
    required this.transactionCount,
  });

  final String itemId;
  final String itemName;
  final String sku;
  final String unit;
  final String? imageUrl;
  int totalOut;
  int transactionCount;
}
