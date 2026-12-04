import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/beranda_model.dart';

class SevenDayChart extends StatelessWidget {
  final List<GrafikHariItem> items;

  const SevenDayChart({super.key, required this.items});

  static String formatBarLabel(double kg) {
    if (kg >= 10000) {
      return '${(kg / 1000).toStringAsFixed(1)}k';
    }
    if ((kg - kg.roundToDouble()).abs() < 0.05) {
      return AppFormatters.number(kg.round());
    }
    return kg.toStringAsFixed(1).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('Belum ada data grafik 7 hari.')),
      );
    }

    final maxVal = items.fold<double>(
      0,
      (prev, e) => math.max(prev, e.totalKg),
    );
    final isEmptyAll = maxVal <= 0;
    final maxY = isEmptyAll ? 100.0 : (maxVal * 1.3).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isEmptyAll)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCream,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderSoft),
            ),
            child: Row(
              children: [
                Icon(Icons.bar_chart, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Belum ada transaksi — grafik akan bergerak otomatis setelah ada setoran masuk.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SizedBox(
            height: 224,
            child: BarChart(
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              BarChartData(
                maxY: maxY,
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppTheme.borderSoft,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: false,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => Colors.transparent,
                    tooltipPadding: EdgeInsets.zero,
                    tooltipMargin: 3,
                    fitInsideHorizontally: true,
                    fitInsideVertically: false,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final idx = group.x;
                      if (idx < 0 || idx >= items.length) return null;
                      final val = items[idx].totalKg;
                      if (val <= 0) return null;
                      final isToday = idx == items.length - 1;
                      return BarTooltipItem(
                        formatBarLabel(val),
                        TextStyle(
                          color: isToday
                              ? AppTheme.accentAmber
                              : AppTheme.primaryGreenDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 9.5,
                          height: 1.0,
                        ),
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
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        AppFormatters.number(value.round()),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= items.length) {
                        return const SizedBox.shrink();
                      }
                      final isToday = idx == items.length - 1;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          items[idx].label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isToday ? FontWeight.bold : FontWeight.w600,
                            color: isToday
                                ? AppTheme.accentAmber
                                : Colors.grey.shade800,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: List.generate(items.length, (idx) {
                final item = items[idx];
                final isToday = idx == items.length - 1;
                return BarChartGroupData(
                  x: idx,
                  showingTooltipIndicators:
                      !isEmptyAll && item.totalKg > 0 ? const [0] : const [],
                  barRods: [
                    BarChartRodData(
                      toY: item.totalKg,
                      width: 20,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      color: isToday
                          ? AppTheme.accentAmber
                          : AppTheme.primaryGreen,
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: AppTheme.surfaceCream,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: const [
            _ChartLegendDot(
              color: AppTheme.primaryGreen,
              label: '6 Hari Sebelumnya',
            ),
            _ChartLegendDot(
              color: AppTheme.accentAmber,
              label: 'Hari Ini',
            ),
          ],
        ),
      ],
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartLegendDot({required this.color, required this.label});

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
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}
