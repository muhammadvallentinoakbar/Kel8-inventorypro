import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/models/item_model.dart';
import '../../../../data/models/report_model.dart';

class _ChartColors {
  _ChartColors._();

  static const Color bgPrimary = Color(0xFF090909);
  static const Color bgSecondary = Color(0xFF151515);
  static const Color cardBg = Color(0xFF1C1C1C);
  static const Color cardInner = Color(0xFF111111);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD978);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);

  static const Color coralOut = Color(0xFFF43F5E);
  static const Color coralText = Color(0xFFFCA5A5);

  static const Color emeraldSafe = Color(0xFF22C55E);
  static const Color emeraldText = Color(0xFF4ADE80);
  static const Color amberLow = Color(0xFFF59E0B);
  static const Color amberText = Color(0xFFFBBF24);
}

/// Widget grafik batang (`fl_chart`) bertema **Luxury Dark Gold** untuk
/// membandingkan jumlah stok masuk (Gold) dan stok keluar (Coral) pada periode
/// laporan yang dipilih.
class StockReportChart extends StatelessWidget {
  const StockReportChart({
    super.key,
    required this.buckets,
    required this.periodLabel,
    this.isLoading = false,
  });

  final List<ReportChartBucket> buckets;
  final String periodLabel;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final numberFormat = NumberFormat('#,##0', 'id_ID');
    final hasData =
        buckets.isNotEmpty &&
        buckets.any((b) => b.stockIn > 0 || b.stockOut > 0);

    return _LuxuryChartShell(
      title: 'Grafik Barang Masuk & Keluar',
      subtitle: 'Pergerakan kuantitas stok • $periodLabel',
      icon: Icons.bar_chart_rounded,
      headerTrailing: const Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          _LegendItem(
            color: _ChartColors.goldHighlight,
            label: 'Barang Masuk',
          ),
          _LegendItem(
            color: _ChartColors.coralOut,
            label: 'Barang Keluar',
          ),
        ],
      ),
      child: isLoading && !hasData
          ? const _ChartSkeletonBox(height: 260)
          : !hasData
          ? _EmptyChartState(
              icon: Icons.bar_chart_rounded,
              title: 'Belum ada transaksi pada periode ini',
              subtitle:
                  'Catat stok masuk atau keluar pada $periodLabel untuk melihat grafik pergerakan stok.',
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final minChartWidth = math.max(
                  constraints.maxWidth,
                  buckets.length * 54.0,
                );
                final maxYVal = buckets.fold<int>(
                  0,
                  (maxVal, b) => math.max(maxVal, b.maxValue),
                );
                final topY = _computeNiceMaxY(maxYVal);
                final yInterval = _computeNiceInterval(topY);

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: minChartWidth,
                    height: 265,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12, right: 12),
                      child: BarChart(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        BarChartData(
                          maxY: topY,
                          minY: 0,
                          alignment: BarChartAlignment.spaceAround,
                          groupsSpace: 14,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: yInterval,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: _ChartColors.goldPrimary.withValues(
                                alpha: 0.14,
                              ),
                              strokeWidth: 1,
                              dashArray: const [4, 4],
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border(
                              bottom: BorderSide(
                                color: _ChartColors.goldPrimary.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                              left: BorderSide(
                                color: _ChartColors.goldPrimary.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                            ),
                          ),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => _ChartColors.cardInner,
                              tooltipBorder: BorderSide(
                                color: _ChartColors.goldPrimary.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                              tooltipBorderRadius: BorderRadius.circular(12),
                              tooltipPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              getTooltipItem:
                                  (group, groupIndex, rod, rodIndex) {
                                    final bucket = buckets[group.x.toInt()];
                                    return BarTooltipItem(
                                      '${bucket.tooltipLabel}\n',
                                      const TextStyle(
                                        color: _ChartColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                      children: [
                                        TextSpan(
                                          text:
                                              'Masuk: ${numberFormat.format(bucket.stockIn)}\n',
                                          style: const TextStyle(
                                            color: _ChartColors.goldHighlight,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        TextSpan(
                                          text:
                                              'Keluar: ${numberFormat.format(bucket.stockOut)}',
                                          style: const TextStyle(
                                            color: _ChartColors.coralText,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 44,
                                interval: yInterval,
                                getTitlesWidget: (value, meta) {
                                  if (value < 0) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      _compactNumber(value.toInt()),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _ChartColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 30,
                                getTitlesWidget: (value, meta) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= buckets.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return SideTitleWidget(
                                    meta: meta,
                                    space: 8,
                                    child: Text(
                                      buckets[idx].label,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _ChartColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(buckets.length, (index) {
                            final bucket = buckets[index];
                            final rodWidth = buckets.length > 10 ? 10.0 : 14.0;
                            return BarChartGroupData(
                              x: index,
                              barsSpace: 4,
                              barRods: [
                                BarChartRodData(
                                  toY: bucket.stockIn.toDouble(),
                                  gradient: const LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      _ChartColors.goldPrimary,
                                      _ChartColors.goldHighlight,
                                    ],
                                  ),
                                  width: rodWidth,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5),
                                  ),
                                ),
                                BarChartRodData(
                                  toY: bucket.stockOut.toDouble(),
                                  color: _ChartColors.coralOut,
                                  width: rodWidth,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  static double _computeNiceMaxY(int maxVal) {
    if (maxVal <= 0) return 10;
    if (maxVal <= 5) return 5;
    final magnitude = math.pow(10, (math.log(maxVal) / math.ln10).floor());
    final normalized = maxVal / magnitude;
    final niceMultiplier = normalized <= 1.2
        ? 1.5
        : normalized <= 2
        ? 2.5
        : normalized <= 5
        ? 5.0
        : 10.0;
    return (niceMultiplier * magnitude).ceilToDouble();
  }

  static double _computeNiceInterval(double maxY) {
    final step = maxY / 4;
    if (step <= 1) return 1;
    return step.ceilToDouble();
  }

  static String _compactNumber(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k';
    }
    return value.toString();
  }
}

/// Donut chart distribusi kategori barang berdasarkan data [ItemModel] asli.
class CategoryDistributionChart extends StatefulWidget {
  const CategoryDistributionChart({
    super.key,
    required this.items,
    this.isLoading = false,
  });

  final List<ItemModel> items;
  final bool isLoading;

  @override
  State<CategoryDistributionChart> createState() =>
      _CategoryDistributionChartState();
}

class _CategoryDistributionChartState extends State<CategoryDistributionChart> {
  int _touchedIndex = -1;

  static const List<Color> _palette = [
    _ChartColors.goldHighlight,
    _ChartColors.goldPrimary,
    _ChartColors.emeraldText,
    _ChartColors.amberText,
    _ChartColors.coralText,
    Color(0xFFC084FC),
    Color(0xFF94A3B8),
  ];

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    for (final item in widget.items) {
      final raw = item.categoryName?.trim();
      final label = (raw != null && raw.isNotEmpty) ? raw : 'Tanpa Kategori';
      counts[label] = (counts[label] ?? 0) + 1;
    }

    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = widget.items.length;

    return _LuxuryChartShell(
      title: 'Distribusi Kategori Barang',
      subtitle: 'Proporsi jumlah item aktif per kategori',
      icon: Icons.pie_chart_outline_rounded,
      child: widget.isLoading && entries.isEmpty
          ? const _ChartSkeletonBox(height: 220)
          : entries.isEmpty
          ? const _EmptyChartState(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Belum ada data barang',
              subtitle: 'Tambahkan barang untuk melihat distribusi kategori.',
            )
          : LayoutBuilder(
              builder: (context, c) {
                final sideBySide = c.maxWidth >= 460;
                final chartBox = SizedBox(
                  width: 175,
                  height: 175,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        duration: const Duration(milliseconds: 320),
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 48,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.touchedSection == null) {
                                  _touchedIndex = -1;
                                } else {
                                  _touchedIndex = response
                                      .touchedSection!
                                      .touchedSectionIndex;
                                }
                              });
                            },
                          ),
                          sections: List.generate(entries.length, (i) {
                            final e = entries[i];
                            final isTouched = i == _touchedIndex;
                            final color = _palette[i % _palette.length];
                            final pct = total > 0
                                ? ((e.value / total) * 100).round()
                                : 0;
                            return PieChartSectionData(
                              color: color,
                              value: e.value.toDouble(),
                              radius: isTouched ? 36 : 30,
                              title: pct >= 10 ? '$pct%' : '',
                              titleStyle: const TextStyle(
                                color: _ChartColors.bgPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            );
                          }),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$total',
                            style: const TextStyle(
                              color: _ChartColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'Jenis',
                            style: TextStyle(
                              color: _ChartColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );

                final legendList = Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(entries.length, (i) {
                    final e = entries[i];
                    final color = _palette[i % _palette.length];
                    final pct = total > 0 ? (e.value / total) * 100 : 0.0;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: i == entries.length - 1 ? 0 : 8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              e.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ChartColors.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${e.value} (${pct.toStringAsFixed(0)}%)',
                            style: const TextStyle(
                              color: _ChartColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                );

                if (!sideBySide) {
                  return Column(
                    children: [
                      chartBox,
                      const SizedBox(height: 16),
                      legendList,
                    ],
                  );
                }

                return Row(
                  children: [
                    chartBox,
                    const SizedBox(width: 18),
                    Expanded(child: legendList),
                  ],
                );
              },
            ),
    );
  }
}

/// Visualisasi perbandingan kondisi stok (Stok Aman, Stok Menipis, Stok Habis).
class StockConditionChartCard extends StatelessWidget {
  const StockConditionChartCard({
    super.key,
    required this.items,
    this.isLoading = false,
  });

  final List<ItemModel> items;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final total = items.length;
    final outCount = items.where((i) => i.stock <= 0).length;
    final lowCount = items.where((i) => i.isLowStock && i.stock > 0).length;
    final safeCount = items.where((i) => !i.isLowStock).length;

    return _LuxuryChartShell(
      title: 'Grafik Kondisi Stok',
      subtitle: 'Perbandingan kesehatan ketersediaan inventaris',
      icon: Icons.monitor_heart_outlined,
      child: isLoading && total == 0
          ? const _ChartSkeletonBox(height: 220)
          : total == 0
          ? const _EmptyChartState(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada data inventaris',
              subtitle: 'Tambahkan barang untuk memantau status kondisi stok.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ConditionProgressBar(
                  label: 'Stok Aman',
                  count: safeCount,
                  total: total,
                  color: _ChartColors.emeraldSafe,
                  textColor: _ChartColors.emeraldText,
                ),
                const SizedBox(height: 14),
                _ConditionProgressBar(
                  label: 'Stok Menipis (Mendekati Batas Minimum)',
                  count: lowCount,
                  total: total,
                  color: _ChartColors.amberLow,
                  textColor: _ChartColors.amberText,
                ),
                const SizedBox(height: 14),
                _ConditionProgressBar(
                  label: 'Stok Habis / Kritis (0 Unit)',
                  count: outCount,
                  total: total,
                  color: _ChartColors.coralOut,
                  textColor: _ChartColors.coralText,
                ),
              ],
            ),
    );
  }
}

class _ConditionProgressBar extends StatelessWidget {
  const _ConditionProgressBar({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
    required this.textColor,
  });

  final String label;
  final int count;
  final int total;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final ratio = total > 0 ? (count / total).clamp(0.0, 1.0) : 0.0;
    final pct = (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _ChartColors.cardInner,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _ChartColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$count item ($pct%)',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              width: double.infinity,
              color: _ChartColors.cardBg,
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LuxuryChartShell extends StatelessWidget {
  const _LuxuryChartShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.headerTrailing,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final Widget? headerTrailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ChartColors.cardBg.withValues(alpha: 0.96),
            _ChartColors.bgSecondary.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ChartColors.goldPrimary.withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.44),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final titleRow = Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _ChartColors.goldPrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _ChartColors.goldPrimary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: _ChartColors.goldHighlight,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: _ChartColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _ChartColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              if (headerTrailing == null) return titleRow;
              if (c.maxWidth < 520) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleRow,
                    const SizedBox(height: 10),
                    headerTrailing!,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: titleRow),
                  const SizedBox(width: 12),
                  headerTrailing!,
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _ChartColors.cardInner,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _ChartColors.goldPrimary.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: _ChartColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartSkeletonBox extends StatelessWidget {
  const _ChartSkeletonBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _ChartColors.cardInner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _ChartColors.goldPrimary.withValues(alpha: 0.14),
        ),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: _ChartColors.goldHighlight),
      ),
    );
  }
}

class _EmptyChartState extends StatelessWidget {
  const _EmptyChartState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 205,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _ChartColors.cardInner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _ChartColors.goldPrimary.withValues(alpha: 0.16),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 38,
            color: _ChartColors.goldPrimary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _ChartColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: _ChartColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
