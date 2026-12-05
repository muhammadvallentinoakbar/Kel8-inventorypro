import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/inventory_palette.dart';
import '../../../../data/models/report_model.dart';

/// Widget grafik batang (`fl_chart`) untuk membandingkan jumlah stok masuk
/// dan stok keluar pada periode laporan yang dipilih.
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

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Grafik Transaksi Stok',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: InventoryPalette.slateDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Perbandingan stok masuk & keluar • $periodLabel',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: InventoryPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _LegendItem(
                    color: InventoryPalette.accentEmerald,
                    label: 'Stok Masuk',
                  ),
                  _LegendItem(
                    color: InventoryPalette.accentRose,
                    label: 'Stok Keluar',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (isLoading && !hasData)
            const SizedBox(
              height: 240,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!hasData)
            _EmptyChartState(periodLabel: periodLabel)
          else
            LayoutBuilder(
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
                    height: 260,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12, right: 10),
                      child: BarChart(
                        BarChartData(
                          maxY: topY,
                          minY: 0,
                          alignment: BarChartAlignment.spaceAround,
                          groupsSpace: 14,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: yInterval,
                            getDrawingHorizontalLine: (value) => const FlLine(
                              color: InventoryPalette.cardBorder,
                              strokeWidth: 1,
                              dashArray: [4, 4],
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: const Border(
                              bottom: BorderSide(
                                color: InventoryPalette.cardBorder,
                              ),
                              left: BorderSide(
                                color: InventoryPalette.cardBorder,
                              ),
                            ),
                          ),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => InventoryPalette.slateDark,
                              tooltipBorderRadius: BorderRadius.circular(10),
                              tooltipPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final bucket = buckets[group.x.toInt()];
                                return BarTooltipItem(
                                  '${bucket.tooltipLabel}\n',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                  children: [
                                    TextSpan(
                                      text:
                                          'Masuk: ${numberFormat.format(bucket.stockIn)}\n',
                                      style: const TextStyle(
                                        color: Color(0xFF6EE7B7),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          'Keluar: ${numberFormat.format(bucket.stockOut)}',
                                      style: const TextStyle(
                                        color: Color(0xFFFDA4AF),
                                        fontWeight: FontWeight.w600,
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
                                reservedSize: 42,
                                interval: yInterval,
                                getTitlesWidget: (value, meta) {
                                  if (value < 0) return const SizedBox.shrink();
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      _compactNumber(value.toInt()),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: InventoryPalette.textMuted,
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
                                        color: InventoryPalette.slateMid,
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
                                  color: InventoryPalette.accentEmerald,
                                  width: rodWidth,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5),
                                  ),
                                ),
                                BarChartRodData(
                                  toY: bucket.stockOut.toDouble(),
                                  color: InventoryPalette.accentRose,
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
        ],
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

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: InventoryPalette.slateMid,
          ),
        ),
      ],
    );
  }
}

class _EmptyChartState extends StatelessWidget {
  const _EmptyChartState({required this.periodLabel});

  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: InventoryPalette.inputFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.bar_chart_rounded,
            size: 40,
            color: InventoryPalette.textMuted,
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada transaksi pada periode ini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: InventoryPalette.slateMid,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Catat stok masuk atau keluar pada $periodLabel untuk melihat grafik.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: InventoryPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
