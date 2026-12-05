import 'package:intl/intl.dart';

import 'item_model.dart';
import 'stock_transaction_model.dart';

/// Pilihan filter periode laporan.
enum ReportPeriodType {
  today('Hari Ini'),
  thisWeek('Minggu Ini'),
  thisMonth('Bulan Ini'),
  thisYear('Tahun Ini'),
  custom('Rentang Khusus');

  const ReportPeriodType(this.label);

  final String label;
}

/// Rentang tanggal laporan dalam waktu lokal dengan batas awal & akhir hari yang konsisten.
class ReportDateRange {
  const ReportDateRange({
    required this.type,
    required this.start,
    required this.end,
  });

  final ReportPeriodType type;
  final DateTime start;
  final DateTime end;

  factory ReportDateRange.fromPeriod(
    ReportPeriodType type, {
    DateTime? customStart,
    DateTime? customEnd,
    DateTime? referenceNow,
  }) {
    final now = (referenceNow ?? DateTime.now()).toLocal();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    switch (type) {
      case ReportPeriodType.today:
        return ReportDateRange(type: type, start: todayStart, end: todayEnd);
      case ReportPeriodType.thisWeek:
        final monday = todayStart.subtract(Duration(days: now.weekday - 1));
        final sunday = monday.add(const Duration(days: 6));
        return ReportDateRange(
          type: type,
          start: monday,
          end: DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59, 999),
        );
      case ReportPeriodType.thisMonth:
        final firstDay = DateTime(now.year, now.month, 1);
        final lastDay = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
        return ReportDateRange(type: type, start: firstDay, end: lastDay);
      case ReportPeriodType.thisYear:
        final firstDay = DateTime(now.year, 1, 1);
        final lastDay = DateTime(now.year, 12, 31, 23, 59, 59, 999);
        return ReportDateRange(type: type, start: firstDay, end: lastDay);
      case ReportPeriodType.custom:
        final s = (customStart ?? todayStart).toLocal();
        final e = (customEnd ?? s).toLocal();
        final normalizedStart = s.isAfter(e) ? e : s;
        final normalizedEnd = s.isAfter(e) ? s : e;
        return ReportDateRange(
          type: type,
          start: DateTime(
            normalizedStart.year,
            normalizedStart.month,
            normalizedStart.day,
          ),
          end: DateTime(
            normalizedEnd.year,
            normalizedEnd.month,
            normalizedEnd.day,
            23,
            59,
            59,
            999,
          ),
        );
    }
  }

  /// Jumlah hari inklusif dalam rentang tanggal.
  int get totalDays {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    return endDay.difference(startDay).inDays + 1;
  }

  /// Format label periode dalam bahasa Indonesia untuk UI & PDF.
  String get formattedLabel {
    final df = DateFormat('dd MMM yyyy', 'id_ID');
    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return '${type.label} (${df.format(start)})';
    }
    return '${df.format(start)} - ${df.format(end)}';
  }
}

/// Ringkasan metrik utama laporan stok & inventaris.
class ReportSummary {
  const ReportSummary({
    required this.totalStockIn,
    required this.totalStockOut,
    required this.inTransactionCount,
    required this.outTransactionCount,
    required this.totalItemTypes,
    required this.lowStockItemCount,
  });

  static const empty = ReportSummary(
    totalStockIn: 0,
    totalStockOut: 0,
    inTransactionCount: 0,
    outTransactionCount: 0,
    totalItemTypes: 0,
    lowStockItemCount: 0,
  );

  final int totalStockIn;
  final int totalStockOut;
  final int inTransactionCount;
  final int outTransactionCount;
  final int totalItemTypes;
  final int lowStockItemCount;

  int get totalTransactions => inTransactionCount + outTransactionCount;
  int get netChange => totalStockIn - totalStockOut;
}

/// Satu titik/kelompok batang pada grafik perbandingan stok masuk & keluar.
class ReportChartBucket {
  const ReportChartBucket({
    required this.label,
    required this.tooltipLabel,
    required this.stockIn,
    required this.stockOut,
  });

  final String label;
  final String tooltipLabel;
  final int stockIn;
  final int stockOut;

  int get maxValue => stockIn > stockOut ? stockIn : stockOut;
}

/// Agregasi barang yang paling sering mengalami transaksi stok keluar (OUT).
class TopOutgoingItem {
  const TopOutgoingItem({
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
  final int totalOut;
  final int transactionCount;
}

/// Bundel data mentah yang diambil dari Supabase untuk kebutuhan laporan.
class ReportFetchResult {
  const ReportFetchResult({
    required this.items,
    required this.transactions,
  });

  final List<ItemModel> items;
  final List<StockTransactionModel> transactions;
}
