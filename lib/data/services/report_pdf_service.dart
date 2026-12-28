import 'dart:math' as math;
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/item_model.dart';
import '../models/report_model.dart';
import '../models/stock_transaction_model.dart';
import 'report_pdf_exporter_stub.dart'
    if (dart.library.js_interop) 'report_pdf_exporter_web.dart'
    if (dart.library.io) 'report_pdf_exporter_io.dart';

/// Service untuk menghasilkan dokumen PDF **Executive Corporate Report**
/// InventoryPro (konsep Black, Gold & White) dan mengekspornya sesuai platform.
class ReportPdfService {
  // Palet Executive Corporate Report - Black, Gold & White
  static const PdfColor _blackNavy = PdfColor.fromInt(0xFF0F131B);
  static const PdfColor _charcoal = PdfColor.fromInt(0xFF1A202C);
  static const PdfColor _inkDark = PdfColor.fromInt(0xFF111827);
  static const PdfColor _inkMuted = PdfColor.fromInt(0xFF4B5563);
  static const PdfColor _inkSubtle = PdfColor.fromInt(0xFF6B7280);

  static const PdfColor _goldPrimary = PdfColor.fromInt(0xFFD4AF37);
  static const PdfColor _goldDeep = PdfColor.fromInt(0xFFA67C1E);
  static const PdfColor _goldTint = PdfColor.fromInt(0xFFFDF8EA);

  static const PdfColor _white = PdfColors.white;
  static const PdfColor _surfaceLight = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _surfaceZebra = PdfColor.fromInt(0xFFF3F4F6);
  static const PdfColor _borderLight = PdfColor.fromInt(0xFFE5E7EB);

  static const PdfColor _greenSafe = PdfColor.fromInt(0xFF15803D);
  static const PdfColor _greenTint = PdfColor.fromInt(0xFFDCFCE7);
  static const PdfColor _amberWarn = PdfColor.fromInt(0xFFB45309);
  static const PdfColor _amberTint = PdfColor.fromInt(0xFFFEF3C7);
  static const PdfColor _redDanger = PdfColor.fromInt(0xFFB91C1C);
  static const PdfColor _redTint = PdfColor.fromInt(0xFFFEE2E2);

  /// Membuat bytes PDF laporan dan mengekspornya pada platform aktif.
  Future<String> exportReportPdf({
    required ReportDateRange dateRange,
    required ReportSummary summary,
    required List<ReportChartBucket> chartBuckets,
    required List<TopOutgoingItem> topOutgoingItems,
    required List<StockTransactionModel> transactions,
    List<ItemModel> items = const [],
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
      items: items,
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

  /// Membangun dokumen PDF A4 bertema Executive Corporate Report (Black, Gold & White).
  Future<Uint8List> buildPdfBytes({
    required ReportDateRange dateRange,
    required ReportSummary summary,
    required List<ReportChartBucket> chartBuckets,
    required List<TopOutgoingItem> topOutgoingItems,
    required List<StockTransactionModel> transactions,
    List<ItemModel> items = const [],
    StockTransactionType? activeTypeFilter,
    String searchQuery = '',
    String? generatedBy,
    DateTime? generatedAt,
  }) async {
    final pdf = pw.Document(
      title: 'Laporan Inventaris Perusahaan - InventoryPro',
      author: generatedBy ?? 'InventoryPro',
      creator: 'InventoryPro Analytics Engine',
    );

    final numFmt = NumberFormat('#,##0', 'id_ID');
    final dateTimeFmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    final printDateFmt = DateFormat('dd/MM/yyyy HH:mm', 'id_ID');
    final createdAt = generatedAt ?? DateTime.now();

    final filterParts = <String>[];
    if (activeTypeFilter != null) {
      filterParts.add('Jenis: ${activeTypeFilter.label}');
    }
    if (searchQuery.trim().isNotEmpty) {
      filterParts.add('Cari: "${searchQuery.trim()}"');
    }
    final filterText = filterParts.isEmpty
        ? 'Semua transaksi'
        : filterParts.join(' | ');

    final health = _StockHealthBreakdown.fromData(
      items: items,
      summary: summary,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 24, 28, 28),
        header: (context) => _buildPageHeader(
          pageNumber: context.pageNumber,
          periodLabel: dateRange.formattedLabel,
          generatedAtLabel: dateTimeFmt.format(createdAt),
          generatedBy: generatedBy,
          filterText: filterText,
        ),
        footer: (context) => _buildPageFooter(
          context: context,
          printDateText: printDateFmt.format(createdAt),
        ),
        build: (context) => [
          _buildSectionHeading(
            number: '01',
            title: 'Ringkasan Statistik Inventaris',
            subtitle:
                'Metrik pergerakan stok dan status ketersediaan barang pada periode aktif',
          ),
          pw.SizedBox(height: 8),
          _buildSummaryGrid(
            summary: summary,
            health: health,
            numFmt: numFmt,
          ),
          pw.SizedBox(height: 16),
          _buildSectionHeading(
            number: '02',
            title: 'Visualisasi Transaksi Barang Masuk & Keluar',
            subtitle:
                'Perbandingan kuantitas stok masuk dan stok keluar berdasarkan interval waktu',
          ),
          pw.SizedBox(height: 8),
          _buildMovementChartSection(
            buckets: chartBuckets,
            summary: summary,
            numFmt: numFmt,
          ),
          pw.SizedBox(height: 16),
          _buildSectionHeading(
            number: '03',
            title: 'Kondisi Persediaan & Monitoring Stok Menipis',
            subtitle:
                'Proporsi kesehatan stok serta daftar barang yang memerlukan perhatian pengadaan',
          ),
          pw.SizedBox(height: 8),
          _buildInventoryHealthCard(
            health: health,
            items: items,
            numFmt: numFmt,
          ),
          if (health.attentionItems.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            _buildAttentionItemsTable(health.attentionItems, numFmt),
          ],
          pw.SizedBox(height: 16),
          _buildSectionHeading(
            number: '04',
            title: 'Barang Paling Sering Keluar (Top Outgoing)',
            subtitle:
                'Daftar produk dengan akumulasi transaksi stok keluar tertinggi',
          ),
          pw.SizedBox(height: 8),
          _buildTopOutgoingTable(topOutgoingItems, numFmt),
          pw.SizedBox(height: 16),
          _buildSectionHeading(
            number: '05',
            title: 'Riwayat Transaksi Stok',
            subtitle: 'Filter aktif: $filterText',
          ),
          pw.SizedBox(height: 8),
          _buildTransactionTable(transactions, numFmt, dateTimeFmt),
          pw.SizedBox(height: 16),
          _buildSectionHeading(
            number: '06',
            title: 'Kesimpulan & Rekomendasi Inventaris',
            subtitle:
                'Evaluasi ringkas kondisi persediaan dan arus keluar-masuk barang',
          ),
          pw.SizedBox(height: 8),
          _buildExecutiveConclusion(
            dateRange: dateRange,
            summary: summary,
            health: health,
            topOutgoingItems: topOutgoingItems,
            numFmt: numFmt,
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildPageHeader({
    required int pageNumber,
    required String periodLabel,
    required String generatedAtLabel,
    required String filterText,
    String? generatedBy,
  }) {
    final userDisplay =
        (generatedBy != null && generatedBy.trim().isNotEmpty)
        ? generatedBy.trim()
        : 'Administrator Gudang';

    if (pageNumber > 1) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 12),
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(color: _goldPrimary, width: 1.0),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Row(
              children: [
                _buildLogoMark(size: 16),
                pw.SizedBox(width: 7),
                pw.Text(
                  'INVENTORYPRO',
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _blackNavy,
                    letterSpacing: 0.6,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Text(
                  '|  Laporan Inventaris Perusahaan',
                  style: const pw.TextStyle(fontSize: 8.5, color: _inkMuted),
                ),
              ],
            ),
            pw.Text(
              'Periode: $periodLabel',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: _goldDeep,
              ),
            ),
          ],
        ),
      );
    }

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      decoration: pw.BoxDecoration(
        color: _blackNavy,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _goldPrimary, width: 1.0),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Garis aksen emas eksekutif di bagian atas
          pw.Container(
            height: 4,
            decoration: const pw.BoxDecoration(
              color: _goldPrimary,
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(9),
                topRight: pw.Radius.circular(9),
              ),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          _buildLogoMark(size: 34),
                          pw.SizedBox(width: 11),
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'INVENTORYPRO',
                                  style: pw.TextStyle(
                                    color: _goldPrimary,
                                    fontSize: 9,
                                    fontWeight: pw.FontWeight.bold,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                pw.SizedBox(height: 2),
                                pw.Text(
                                  'LAPORAN INVENTARIS PERUSAHAAN',
                                  style: pw.TextStyle(
                                    color: _white,
                                    fontSize: 15.5,
                                    fontWeight: pw.FontWeight.bold,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                pw.SizedBox(height: 2),
                                pw.Text(
                                  'Analisis Pergerakan Stok, Kondisi Persediaan & Audit Transaksi',
                                  style: const pw.TextStyle(
                                    color: PdfColor.fromInt(0xFFCBD5E1),
                                    fontSize: 8.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 10),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: pw.BoxDecoration(
                        color: _goldPrimary,
                        borderRadius: pw.BorderRadius.circular(5),
                      ),
                      child: pw.Text(
                        'EXECUTIVE REPORT',
                        style: pw.TextStyle(
                          color: _blackNavy,
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _charcoal,
                    borderRadius: pw.BorderRadius.circular(6),
                    border: pw.Border.all(
                      color: const PdfColor.fromInt(0xFF333B4C),
                      width: 0.7,
                    ),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _buildHeaderMetaCol('PERIODE LAPORAN', periodLabel),
                      pw.SizedBox(width: 10),
                      _buildHeaderMetaCol('TANGGAL PEMBUATAN', generatedAtLabel),
                      pw.SizedBox(width: 10),
                      _buildHeaderMetaCol('PENGGUNA / PIC', userDisplay),
                      pw.SizedBox(width: 10),
                      _buildHeaderMetaCol('CAKUPAN FILTER', filterText),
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

  pw.Widget _buildLogoMark({required double size}) {
    final inner = size * 0.48;
    return pw.Container(
      width: size,
      height: size,
      decoration: pw.BoxDecoration(
        color: _goldPrimary,
        borderRadius: pw.BorderRadius.circular(size * 0.24),
      ),
      alignment: pw.Alignment.center,
      child: pw.Container(
        width: inner,
        height: inner,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _blackNavy, width: size >= 28 ? 2 : 1.4),
          borderRadius: pw.BorderRadius.circular(inner * 0.2),
        ),
        alignment: pw.Alignment.center,
        child: pw.Container(
          width: inner * 0.42,
          height: inner * 0.42,
          color: _blackNavy,
        ),
      ),
    );
  }

  pw.Widget _buildHeaderMetaCol(String label, String value) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              color: _goldPrimary,
              fontSize: 7,
              letterSpacing: 0.4,
            ),
          ),
          pw.SizedBox(height: 2.5),
          pw.Text(
            value,
            maxLines: 2,
            style: pw.TextStyle(
              color: _white,
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPageFooter({
    required pw.Context context,
    required String printDateText,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 7),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _goldPrimary, width: 0.8),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'InventoryPro - Laporan Manajemen Stok Resmi',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _inkMuted,
            ),
          ),
          pw.Text(
            'Dicetak: $printDateText  |  Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _inkSubtle),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionHeading({
    required String number,
    required String title,
    required String subtitle,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 22,
          height: 22,
          decoration: pw.BoxDecoration(
            color: _blackNavy,
            borderRadius: pw.BorderRadius.circular(5),
            border: pw.Border.all(color: _goldPrimary, width: 0.8),
          ),
          alignment: pw.Alignment.center,
          child: pw.Text(
            number,
            style: pw.TextStyle(
              color: _goldPrimary,
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 11.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _blackNavy,
                ),
              ),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: _inkSubtle,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSummaryGrid({
    required ReportSummary summary,
    required _StockHealthBreakdown health,
    required NumberFormat numFmt,
  }) {
    final stockSubtitle = health.hasDetailedItems
        ? 'Total stok fisik: ${numFmt.format(health.totalStockUnits)} unit'
        : 'Produk aktif terdaftar';
    final net = summary.netChange;
    final netPrefix = net > 0 ? '+' : '';

    return pw.Column(
      children: [
        pw.Row(
          children: [
            _buildKpiBox(
              label: 'TOTAL BARANG MASUK',
              value: '+${numFmt.format(summary.totalStockIn)}',
              sublabel: '${numFmt.format(summary.inTransactionCount)} transaksi IN',
              accent: _greenSafe,
              valueColor: _greenSafe,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              label: 'TOTAL BARANG KELUAR',
              value: '-${numFmt.format(summary.totalStockOut)}',
              sublabel: '${numFmt.format(summary.outTransactionCount)} transaksi OUT',
              accent: _redDanger,
              valueColor: _redDanger,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              label: 'PERUBAHAN BERSIH (NET)',
              value: '$netPrefix${numFmt.format(net)}',
              sublabel: '${numFmt.format(summary.totalTransactions)} total mutasi',
              accent: _goldPrimary,
              valueColor: _blackNavy,
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          children: [
            _buildKpiBox(
              label: 'TOTAL JENIS BARANG',
              value: numFmt.format(summary.totalItemTypes),
              sublabel: stockSubtitle,
              accent: _blackNavy,
              valueColor: _blackNavy,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              label: 'STOK AMAN',
              value: numFmt.format(health.safeCount),
              sublabel: '${health.safePercentLabel}% dari katalog aktif',
              accent: _greenSafe,
              valueColor: _greenSafe,
            ),
            pw.SizedBox(width: 8),
            _buildKpiBox(
              label: 'PERLU PERHATIAN STOK',
              value: numFmt.format(summary.lowStockItemCount),
              sublabel: health.hasDetailedItems
                  ? '${health.lowOnlyCount} menipis, ${health.outCount} habis'
                  : (summary.lowStockItemCount > 0
                        ? 'Di bawah batas minimum'
                        : 'Seluruh stok aman'),
              accent: summary.lowStockItemCount > 0 ? _amberWarn : _greenSafe,
              valueColor: summary.lowStockItemCount > 0 ? _redDanger : _greenSafe,
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildKpiBox({
    required String label,
    required String value,
    required String sublabel,
    required PdfColor accent,
    required PdfColor valueColor,
  }) {
    return pw.Expanded(
      child: pw.Container(
        decoration: pw.BoxDecoration(
          color: _white,
          border: pw.Border.all(color: _borderLight, width: 0.8),
          borderRadius: pw.BorderRadius.circular(7),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              height: 3,
              decoration: pw.BoxDecoration(
                color: accent,
                borderRadius: const pw.BorderRadius.only(
                  topLeft: pw.Radius.circular(6),
                  topRight: pw.Radius.circular(6),
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 9),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    label,
                    style: pw.TextStyle(
                      fontSize: 7.2,
                      fontWeight: pw.FontWeight.bold,
                      color: _inkSubtle,
                      letterSpacing: 0.3,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    value,
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                      color: valueColor,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    sublabel,
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: _inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildMovementChartSection({
    required List<ReportChartBucket> buckets,
    required ReportSummary summary,
    required NumberFormat numFmt,
  }) {
    final hasData =
        buckets.isNotEmpty &&
        buckets.any((b) => b.stockIn > 0 || b.stockOut > 0);

    if (!hasData) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: _surfaceLight,
          border: pw.Border.all(color: _borderLight),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Belum ada transaksi stok masuk atau keluar pada periode yang dipilih.',
          style: const pw.TextStyle(fontSize: 9.5, color: _inkMuted),
        ),
      );
    }

    final maxVal = math.max(
      1,
      buckets.fold<int>(0, (prev, b) => math.max(prev, b.maxValue)),
    );
    const maxBarWidth = 240.0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _white,
        border: pw.Border.all(color: _borderLight, width: 0.8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                children: [
                  _buildLegendDot(_goldPrimary, 'Barang Masuk (IN)'),
                  pw.SizedBox(width: 14),
                  _buildLegendDot(_redDanger, 'Barang Keluar (OUT)'),
                ],
              ),
              pw.Text(
                'Skala maks: ${numFmt.format(maxVal)} unit  |  Total: +${numFmt.format(summary.totalStockIn)} / -${numFmt.format(summary.totalStockOut)}',
                style: pw.TextStyle(
                  fontSize: 7.8,
                  fontWeight: pw.FontWeight.bold,
                  color: _inkMuted,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: _borderLight, height: 1, thickness: 0.6),
          pw.SizedBox(height: 8),
          ...buckets.map((b) {
            final inWidth = b.stockIn == 0
                ? 2.0
                : math.max(4.0, (b.stockIn / maxVal) * maxBarWidth);
            final outWidth = b.stockOut == 0
                ? 2.0
                : math.max(4.0, (b.stockOut / maxVal) * maxBarWidth);

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.SizedBox(
                    width: 68,
                    child: pw.Text(
                      b.label,
                      style: pw.TextStyle(
                        fontSize: 8.2,
                        fontWeight: pw.FontWeight.bold,
                        color: _inkDark,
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
                              width: inWidth,
                              height: 6.5,
                              decoration: pw.BoxDecoration(
                                color: _goldPrimary,
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 6),
                            pw.Text(
                              '+${numFmt.format(b.stockIn)}',
                              style: pw.TextStyle(
                                fontSize: 7.8,
                                fontWeight: pw.FontWeight.bold,
                                color: _goldDeep,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 2.5),
                        pw.Row(
                          children: [
                            pw.Container(
                              width: outWidth,
                              height: 6.5,
                              decoration: pw.BoxDecoration(
                                color: _redDanger,
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 6),
                            pw.Text(
                              '-${numFmt.format(b.stockOut)}',
                              style: pw.TextStyle(
                                fontSize: 7.8,
                                fontWeight: pw.FontWeight.bold,
                                color: _redDanger,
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

  pw.Widget _buildLegendDot(PdfColor color, String label) {
    return pw.Row(
      children: [
        pw.Container(
          width: 8,
          height: 8,
          decoration: pw.BoxDecoration(
            color: color,
            borderRadius: pw.BorderRadius.circular(2),
          ),
        ),
        pw.SizedBox(width: 5),
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: _inkDark,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildInventoryHealthCard({
    required _StockHealthBreakdown health,
    required List<ItemModel> items,
    required NumberFormat numFmt,
  }) {
    if (health.totalItems == 0) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: _surfaceLight,
          border: pw.Border.all(color: _borderLight),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Belum ada data barang aktif pada inventaris.',
          style: const pw.TextStyle(fontSize: 9.5, color: _inkMuted),
        ),
      );
    }

    const totalBarWidth = 480.0;
    final safeFlex = math.max(0, health.safeCount);
    final lowFlex = math.max(0, health.lowOnlyCount);
    final outFlex = math.max(0, health.outCount);
    final sumFlex = math.max(1, safeFlex + lowFlex + outFlex);

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _white,
        border: pw.Border.all(color: _borderLight, width: 0.8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Distribusi Kesehatan Persediaan (${numFmt.format(health.totalItems)} Jenis Barang)',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: _blackNavy,
                ),
              ),
              if (health.hasDetailedItems)
                pw.Text(
                  'Total Persediaan: ${numFmt.format(health.totalStockUnits)} unit',
                  style: pw.TextStyle(
                    fontSize: 8.2,
                    fontWeight: pw.FontWeight.bold,
                    color: _goldDeep,
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 8),
          // Segmented progress bar proporsional
          pw.ClipRRect(
            horizontalRadius: 4,
            verticalRadius: 4,
            child: pw.Row(
              children: [
                if (safeFlex > 0)
                  pw.Container(
                    width: (safeFlex / sumFlex) * totalBarWidth,
                    height: 10,
                    color: _greenSafe,
                  ),
                if (lowFlex > 0)
                  pw.Container(
                    width: (lowFlex / sumFlex) * totalBarWidth,
                    height: 10,
                    color: _amberWarn,
                  ),
                if (outFlex > 0)
                  pw.Container(
                    width: (outFlex / sumFlex) * totalBarWidth,
                    height: 10,
                    color: _redDanger,
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              _buildHealthStatPill(
                label: 'Stok Aman',
                count: health.safeCount,
                total: health.totalItems,
                accent: _greenSafe,
                bg: _greenTint,
                numFmt: numFmt,
              ),
              pw.SizedBox(width: 8),
              _buildHealthStatPill(
                label: 'Stok Menipis',
                count: health.lowOnlyCount,
                total: health.totalItems,
                accent: _amberWarn,
                bg: _amberTint,
                numFmt: numFmt,
              ),
              pw.SizedBox(width: 8),
              _buildHealthStatPill(
                label: 'Stok Habis / Kritis',
                count: health.outCount,
                total: health.totalItems,
                accent: _redDanger,
                bg: _redTint,
                numFmt: numFmt,
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildHealthStatPill({
    required String label,
    required int count,
    required int total,
    required PdfColor accent,
    required PdfColor bg,
    required NumberFormat numFmt,
  }) {
    final pct = total > 0 ? ((count / total) * 100).toStringAsFixed(1) : '0.0';
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: pw.BoxDecoration(
          color: _surfaceLight,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: _borderLight, width: 0.7),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  children: [
                    pw.Container(
                      width: 7,
                      height: 7,
                      decoration: pw.BoxDecoration(
                        color: accent,
                        shape: pw.BoxShape.circle,
                      ),
                    ),
                    pw.SizedBox(width: 5),
                    pw.Text(
                      label,
                      style: pw.TextStyle(
                        fontSize: 7.8,
                        fontWeight: pw.FontWeight.bold,
                        color: _inkDark,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '$pct% katalog',
                  style: const pw.TextStyle(fontSize: 7.2, color: _inkSubtle),
                ),
              ],
            ),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: pw.BoxDecoration(
                color: bg,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                '${numFmt.format(count)} SKU',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildAttentionItemsTable(
    List<ItemModel> attentionItems,
    NumberFormat numFmt,
  ) {
    final limited = attentionItems.take(10).toList();
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
        color: _goldPrimary,
      ),
      headerDecoration: const pw.BoxDecoration(color: _blackNavy),
      headerAlignment: pw.Alignment.centerLeft,
      cellStyle: const pw.TextStyle(fontSize: 8, color: _inkDark),
      oddRowDecoration: const pw.BoxDecoration(color: _surfaceZebra),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      border: pw.TableBorder.all(color: _borderLight, width: 0.6),
      columnWidths: const {
        0: pw.FixedColumnWidth(26),
        1: pw.FlexColumnWidth(2.6),
        2: pw.FlexColumnWidth(1.4),
        3: pw.FlexColumnWidth(1.4),
        4: pw.FixedColumnWidth(68),
        5: pw.FixedColumnWidth(64),
        6: pw.FixedColumnWidth(64),
      },
      cellAlignments: const {
        0: pw.Alignment.center,
        4: pw.Alignment.centerRight,
        5: pw.Alignment.centerRight,
        6: pw.Alignment.center,
      },
      headers: const [
        'No',
        'Barang Stok Menipis / Habis',
        'SKU',
        'Lokasi Rak',
        'Stok',
        'Stok Min',
        'Status',
      ],
      data: List.generate(limited.length, (i) {
        final item = limited[i];
        final statusText = item.stock <= 0 ? 'HABIS' : 'MENIPIS';
        final rack = (item.rackLocation == null || item.rackLocation!.trim().isEmpty)
            ? '-'
            : item.rackLocation!.trim();
        return [
          '${i + 1}',
          item.name,
          item.sku,
          rack,
          '${numFmt.format(item.stock)} ${item.unit}',
          '${numFmt.format(item.minStock)} ${item.unit}',
          statusText,
        ];
      }),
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
          color: _surfaceLight,
          border: pw.Border.all(color: _borderLight),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Belum ada transaksi stok keluar pada periode ini.',
          style: const pw.TextStyle(fontSize: 9.5, color: _inkMuted),
        ),
      );
    }

    final limited = items.take(10).toList();
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
        color: _goldPrimary,
      ),
      headerDecoration: const pw.BoxDecoration(color: _blackNavy),
      headerAlignment: pw.Alignment.centerLeft,
      cellStyle: const pw.TextStyle(fontSize: 8.5, color: _inkDark),
      oddRowDecoration: const pw.BoxDecoration(color: _surfaceZebra),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: pw.TableBorder.all(color: _borderLight, width: 0.6),
      columnWidths: const {
        0: pw.FixedColumnWidth(28),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(1.6),
        3: pw.FixedColumnWidth(76),
        4: pw.FixedColumnWidth(96),
      },
      cellAlignments: const {
        0: pw.Alignment.center,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      headers: const [
        'No',
        'Nama Barang',
        'SKU',
        'Frekuensi',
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
          color: _surfaceLight,
          border: pw.Border.all(color: _borderLight),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Tidak ada riwayat transaksi sesuai filter.',
          style: const pw.TextStyle(fontSize: 9.5, color: _inkMuted),
        ),
      );
    }

    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 8.2,
        fontWeight: pw.FontWeight.bold,
        color: _goldPrimary,
      ),
      headerDecoration: const pw.BoxDecoration(color: _blackNavy),
      headerAlignment: pw.Alignment.centerLeft,
      cellStyle: const pw.TextStyle(fontSize: 8, color: _inkDark),
      oddRowDecoration: const pw.BoxDecoration(color: _surfaceZebra),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5.5),
      border: pw.TableBorder.all(color: _borderLight, width: 0.6),
      columnWidths: const {
        0: pw.FixedColumnWidth(84),
        1: pw.FlexColumnWidth(2.4),
        2: pw.FlexColumnWidth(1.3),
        3: pw.FixedColumnWidth(42),
        4: pw.FixedColumnWidth(68),
        5: pw.FlexColumnWidth(2.2),
      },
      cellAlignments: const {
        3: pw.Alignment.center,
        4: pw.Alignment.centerRight,
      },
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

  pw.Widget _buildExecutiveConclusion({
    required ReportDateRange dateRange,
    required ReportSummary summary,
    required _StockHealthBreakdown health,
    required List<TopOutgoingItem> topOutgoingItems,
    required NumberFormat numFmt,
  }) {
    final net = summary.netChange;
    final movementStatement = summary.totalTransactions == 0
        ? 'Selama periode ${dateRange.formattedLabel}, belum tercatat aktivitas transaksi barang masuk maupun keluar.'
        : (net > 0
              ? 'Selama periode ${dateRange.formattedLabel}, total stok masuk (${numFmt.format(summary.totalStockIn)}) melampaui stok keluar (${numFmt.format(summary.totalStockOut)}) dengan surplus bersih +${numFmt.format(net)} unit dari ${numFmt.format(summary.totalTransactions)} transaksi.'
              : (net < 0
                    ? 'Selama periode ${dateRange.formattedLabel}, volume stok keluar (${numFmt.format(summary.totalStockOut)}) lebih tinggi dibandingkan stok masuk (${numFmt.format(summary.totalStockIn)}) dengan selisih bersih ${numFmt.format(net)} unit dari ${numFmt.format(summary.totalTransactions)} transaksi.'
                    : 'Selama periode ${dateRange.formattedLabel}, arus stok masuk dan stok keluar berada pada posisi seimbang sebesar ${numFmt.format(summary.totalStockIn)} unit.'));

    final healthStatement = health.totalItems == 0
        ? 'Belum ada produk aktif yang terdaftar dalam katalog inventaris.'
        : (summary.lowStockItemCount == 0
              ? 'Seluruh ${numFmt.format(health.totalItems)} jenis barang aktif (100%) berada pada level stok aman di atas batas minimum.'
              : 'Dari ${numFmt.format(health.totalItems)} jenis barang aktif, sebanyak ${numFmt.format(health.safeCount)} (${health.safePercentLabel}%) berstatus aman dan ${numFmt.format(summary.lowStockItemCount)} barang memerlukan pengadaan ulang (restock) segera.');

    final topItemStatement = topOutgoingItems.isEmpty
        ? null
        : 'Barang dengan pergerakan keluar tertinggi pada periode ini adalah ${topOutgoingItems.first.itemName} (${topOutgoingItems.first.sku}) sebanyak ${numFmt.format(topOutgoingItems.first.totalOut)} ${topOutgoingItems.first.unit}.';

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _goldTint,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _goldPrimary, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Container(
                width: 4,
                height: 14,
                color: _goldPrimary,
              ),
              pw.SizedBox(width: 7),
              pw.Text(
                'RINGKASAN EKSEKUTIF KONDISI INVENTARIS',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: _blackNavy,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          _buildBulletLine(movementStatement),
          pw.SizedBox(height: 4),
          _buildBulletLine(healthStatement),
          if (topItemStatement != null) ...[
            pw.SizedBox(height: 4),
            _buildBulletLine(topItemStatement),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildBulletLine(String text) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          margin: const pw.EdgeInsets.only(top: 3.5),
          width: 4.5,
          height: 4.5,
          decoration: const pw.BoxDecoration(
            color: _goldDeep,
            shape: pw.BoxShape.circle,
          ),
        ),
        pw.SizedBox(width: 7),
        pw.Expanded(
          child: pw.Text(
            text,
            style: const pw.TextStyle(
              fontSize: 8.5,
              color: _inkDark,
              lineSpacing: 2,
            ),
          ),
        ),
      ],
    );
  }
}

class _StockHealthBreakdown {
  const _StockHealthBreakdown({
    required this.totalItems,
    required this.safeCount,
    required this.lowOnlyCount,
    required this.outCount,
    required this.totalStockUnits,
    required this.hasDetailedItems,
    required this.attentionItems,
  });

  factory _StockHealthBreakdown.fromData({
    required List<ItemModel> items,
    required ReportSummary summary,
  }) {
    if (items.isEmpty) {
      final total = summary.totalItemTypes;
      final low = summary.lowStockItemCount.clamp(0, total);
      final safe = math.max(0, total - low);
      return _StockHealthBreakdown(
        totalItems: total,
        safeCount: safe,
        lowOnlyCount: low,
        outCount: 0,
        totalStockUnits: 0,
        hasDetailedItems: false,
        attentionItems: const [],
      );
    }

    int safe = 0;
    int lowOnly = 0;
    int out = 0;
    int totalUnits = 0;
    final attention = <ItemModel>[];

    for (final item in items) {
      totalUnits += item.stock;
      if (item.stock <= 0) {
        out++;
        attention.add(item);
      } else if (item.isLowStock) {
        lowOnly++;
        attention.add(item);
      } else {
        safe++;
      }
    }

    attention.sort((a, b) => a.stock.compareTo(b.stock));

    return _StockHealthBreakdown(
      totalItems: items.length,
      safeCount: safe,
      lowOnlyCount: lowOnly,
      outCount: out,
      totalStockUnits: totalUnits,
      hasDetailedItems: true,
      attentionItems: attention,
    );
  }

  final int totalItems;
  final int safeCount;
  final int lowOnlyCount;
  final int outCount;
  final int totalStockUnits;
  final bool hasDetailedItems;
  final List<ItemModel> attentionItems;

  String get safePercentLabel => totalItems > 0
      ? ((safeCount / totalItems) * 100).toStringAsFixed(1)
      : '0.0';
}
