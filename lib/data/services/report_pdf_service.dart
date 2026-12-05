import 'dart:math' as math;
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/report_model.dart';
import '../models/stock_transaction_model.dart';
import 'report_pdf_exporter_stub.dart'
    if (dart.library.js_interop) 'report_pdf_exporter_web.dart'
    if (dart.library.io) 'report_pdf_exporter_io.dart';

/// Service untuk menghasilkan dokumen PDF Laporan InventoryPro dan
/// mengekspornya sesuai platform (unduh langsung di Web, share/simpan di Android).
class ReportPdfService {
  static const PdfColor _slateDark = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _slateMid = PdfColor.fromInt(0xFF1E293B);
  static const PdfColor _muted = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _border = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _surface = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _amber = PdfColor.fromInt(0xFFF59E0B);
  static const PdfColor _emerald = PdfColor.fromInt(0xFF10B981);
  static const PdfColor _rose = PdfColor.fromInt(0xFFE11D48);
  static const PdfColor _indigo = PdfColor.fromInt(0xFF4F46E5);

  /// Membuat bytes PDF laporan dan mengekspornya pada platform aktif.
  Future<String> exportReportPdf({
    required ReportDateRange dateRange,
    required ReportSummary summary,
    required List<ReportChartBucket> chartBuckets,
    required List<TopOutgoingItem> topOutgoingItems,
    required List<StockTransactionModel> transactions,
    StockTransactionType? activeTypeFilter,
    String searchQuery = '',
    String? generatedBy,
  }) async {
    final now = DateTime.now();
    final bytes = await buildPdfBytes(
      dateRange: dateRange,
      summary: summary,
      chartBuckets: chartBuckets,
      topOutgoingItems: topOutgoingItems,
      transactions: transactions,
      activeTypeFilter: activeTypeFilter,
      searchQuery: searchQuery,
      generatedBy: generatedBy,
      generatedAt: now,
    );

    final fileStamp = DateFormat('yyyyMMdd_HHmm').format(now);
    final fileName = 'Laporan_InventoryPro_$fileStamp.pdf';

    return exportPdfBytes(
      bytes: bytes,
      fileName: fileName,
      subject: 'Laporan InventoryPro - ${dateRange.formattedLabel}',
    );
  }

  /// Membangun dokumen PDF sebagai `Uint8List` (dapat diuji secara unit test).
  Future<Uint8List> buildPdfBytes({
    required ReportDateRange dateRange,
    required ReportSummary summary,
    required List<ReportChartBucket> chartBuckets,
    required List<TopOutgoingItem> topOutgoingItems,
    required List<StockTransactionModel> transactions,
    StockTransactionType? activeTypeFilter,
    String searchQuery = '',
    String? generatedBy,
    DateTime? generatedAt,
  }) async {
    final pdf = pw.Document(
      title: 'Laporan InventoryPro',
      author: generatedBy ?? 'InventoryPro',
    );

    final numFmt = NumberFormat('#,##0', 'id_ID');
    final dateTimeFmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    final createdAt = generatedAt ?? DateTime.now();

    final filterParts = <String>[];
    if (activeTypeFilter != null) {
      filterParts.add('Jenis: ${activeTypeFilter.label}');
    }
    if (searchQuery.trim().isNotEmpty) {
      filterParts.add('Pencarian: "${searchQuery.trim()}"');
    }
    final filterText = filterParts.isEmpty
        ? 'Semua transaksi'
        : filterParts.join(' - ');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _border, width: 0.8)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'InventoryPro - Laporan Manajemen Stok',
                style: const pw.TextStyle(fontSize: 9, color: _muted),
              ),
              pw.Text(
                'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 9, color: _muted),
              ),
            ],
          ),
        ),
        build: (context) => [
          _buildHeader(
            periodLabel: dateRange.formattedLabel,
            generatedAtLabel: dateTimeFmt.format(createdAt),
            generatedBy: generatedBy,
          ),
          pw.SizedBox(height: 16),
          _buildSectionTitle('Ringkasan Stok & Inventaris'),
          pw.SizedBox(height: 8),
          _buildSummaryGrid(summary, numFmt),
          pw.SizedBox(height: 16),
          _buildSectionTitle('Visualisasi Transaksi Stok (Masuk vs Keluar)'),
          pw.SizedBox(height: 8),
          _buildChartSummary(chartBuckets, numFmt),
          pw.SizedBox(height: 16),
          _buildSectionTitle('Barang Paling Sering Keluar (OUT)'),
          pw.SizedBox(height: 8),
          _buildTopOutgoingTable(topOutgoingItems, numFmt),
          pw.SizedBox(height: 16),
          _buildSectionTitle('Riwayat Transaksi ($filterText)'),
          pw.SizedBox(height: 8),
          _buildTransactionTable(transactions, numFmt, dateTimeFmt),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildHeader({
    required String periodLabel,
    required String generatedAtLabel,
    String? generatedBy,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _slateDark,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'LAPORAN INVENTORYPRO',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Manajemen Stok Barang & Riwayat Transaksi',
                    style: const pw.TextStyle(
                      color: PdfColor.fromInt(0xFFCBD5E1),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: _amber,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'LAPORAN RESMI',
                  style: pw.TextStyle(
                    color: _slateDark,
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: _slateMid,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Periode Laporan',
                        style: const pw.TextStyle(
                          color: PdfColor.fromInt(0xFF94A3B8),
                          fontSize: 8.5,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        periodLabel,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Tanggal Dibuat',
                        style: const pw.TextStyle(
                          color: PdfColor.fromInt(0xFF94A3B8),
                          fontSize: 8.5,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        generatedAtLabel,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (generatedBy != null && generatedBy.trim().isNotEmpty)
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Pengguna',
                          style: const pw.TextStyle(
                            color: PdfColor.fromInt(0xFF94A3B8),
                            fontSize: 8.5,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          generatedBy.trim(),
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionTitle(String title) {
    return pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 12.5,
        fontWeight: pw.FontWeight.bold,
        color: _slateDark,
      ),
    );
  }

  pw.Widget _buildSummaryGrid(ReportSummary summary, NumberFormat numFmt) {
    return pw.Column(
      children: [
        pw.Row(
          children: [
            _buildKpiBox(
              'Total Barang Masuk',
              numFmt.format(summary.totalStockIn),
              _emerald,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              'Total Barang Keluar',
              numFmt.format(summary.totalStockOut),
              _rose,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              'Jumlah Transaksi Masuk',
              numFmt.format(summary.inTransactionCount),
              _indigo,
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          children: [
            _buildKpiBox(
              'Jumlah Transaksi Keluar',
              numFmt.format(summary.outTransactionCount),
              _amber,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              'Total Jenis Barang',
              numFmt.format(summary.totalItemTypes),
              _slateMid,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              'Barang Stok Menipis',
              numFmt.format(summary.lowStockItemCount),
              summary.lowStockItemCount > 0 ? _rose : _emerald,
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildKpiBox(String label, String value, PdfColor accent) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: _surface,
          border: pw.Border.all(color: _border, width: 0.8),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(width: 24, height: 3, color: accent),
            pw.SizedBox(height: 6),
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 8.5, color: _muted),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: _slateDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildChartSummary(
    List<ReportChartBucket> buckets,
    NumberFormat numFmt,
  ) {
    final hasData =
        buckets.isNotEmpty &&
        buckets.any((b) => b.stockIn > 0 || b.stockOut > 0);

    if (!hasData) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: _surface,
          border: pw.Border.all(color: _border),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Belum ada transaksi stok pada periode ini.',
          style: const pw.TextStyle(fontSize: 10, color: _muted),
        ),
      );
    }

    final maxVal = math.max(
      1,
      buckets.fold<int>(0, (prev, b) => math.max(prev, b.maxValue)),
    );
    const maxBarWidth = 220.0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _surface,
        border: pw.Border.all(color: _border, width: 0.8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Container(width: 8, height: 8, color: _emerald),
              pw.SizedBox(width: 4),
              pw.Text(
                'Stok Masuk',
                style: const pw.TextStyle(fontSize: 8.5, color: _slateMid),
              ),
              pw.SizedBox(width: 14),
              pw.Container(width: 8, height: 8, color: _rose),
              pw.SizedBox(width: 4),
              pw.Text(
                'Stok Keluar',
                style: const pw.TextStyle(fontSize: 8.5, color: _slateMid),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          ...buckets.map((b) {
            final inWidth = (b.stockIn / maxVal) * maxBarWidth;
            final outWidth = (b.stockOut / maxVal) * maxBarWidth;
            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Row(
                children: [
                  pw.SizedBox(
                    width: 64,
                    child: pw.Text(
                      b.label,
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _slateMid,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          children: [
                            pw.Container(
                              width: math.max(2, inWidth),
                              height: 6,
                              color: _emerald,
                            ),
                            pw.SizedBox(width: 6),
                            pw.Text(
                              '+${numFmt.format(b.stockIn)}',
                              style: const pw.TextStyle(
                                fontSize: 8,
                                color: _emerald,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 2),
                        pw.Row(
                          children: [
                            pw.Container(
                              width: math.max(2, outWidth),
                              height: 6,
                              color: _rose,
                            ),
                            pw.SizedBox(width: 6),
                            pw.Text(
                              '-${numFmt.format(b.stockOut)}',
                              style: const pw.TextStyle(
                                fontSize: 8,
                                color: _rose,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  pw.Widget _buildTopOutgoingTable(
    List<TopOutgoingItem> items,
    NumberFormat numFmt,
  ) {
    if (items.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: _surface,
          border: pw.Border.all(color: _border),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Belum ada transaksi stok keluar pada periode ini.',
          style: const pw.TextStyle(fontSize: 10, color: _muted),
        ),
      );
    }

    final limited = items.take(10).toList();
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _slateDark),
      cellStyle: const pw.TextStyle(fontSize: 8.5, color: _slateDark),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: pw.TableBorder.all(color: _border, width: 0.6),
      headers: const [
        'No',
        'Nama Barang',
        'SKU',
        'Jml Transaksi',
        'Total Keluar',
      ],
      data: List.generate(limited.length, (i) {
        final item = limited[i];
        return [
          '${i + 1}',
          item.itemName,
          item.sku,
          '${numFmt.format(item.transactionCount)}x',
          '${numFmt.format(item.totalOut)} ${item.unit}',
        ];
      }),
    );
  }

  pw.Widget _buildTransactionTable(
    List<StockTransactionModel> transactions,
    NumberFormat numFmt,
    DateFormat dateTimeFmt,
  ) {
    if (transactions.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: _surface,
          border: pw.Border.all(color: _border),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Tidak ada riwayat transaksi sesuai filter.',
          style: const pw.TextStyle(fontSize: 10, color: _muted),
        ),
      );
    }

    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _slateDark),
      cellStyle: const pw.TextStyle(fontSize: 8, color: _slateDark),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      border: pw.TableBorder.all(color: _border, width: 0.6),
      headers: const [
        'Tanggal',
        'Nama Barang',
        'SKU',
        'Jenis',
        'Jumlah',
        'Catatan',
      ],
      data: transactions.map((tx) {
        final sign = tx.isStockIn ? '+' : '-';
        final unit = tx.itemUnit ?? '';
        final note = (tx.catatan == null || tx.catatan!.trim().isEmpty)
            ? '-'
            : tx.catatan!.trim();
        return [
          dateTimeFmt.format(tx.tanggal.toLocal()),
          tx.itemName ?? 'Barang',
          tx.itemSku ?? '-',
          tx.tipe.code,
          '$sign${numFmt.format(tx.jumlah)} $unit'.trim(),
          note,
        ];
      }).toList(),
    );
  }
}
