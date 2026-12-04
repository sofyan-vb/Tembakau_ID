import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/rekap_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/status_banner.dart';

class PemilikHppPage extends StatefulWidget {
  const PemilikHppPage({super.key});

  @override
  State<PemilikHppPage> createState() => _PemilikHppPageState();
}

class _PemilikHppPageState extends State<PemilikHppPage> {
  DateTimeRange _range = DateTimeRange(
    start: AppFormatters.nowWib().subtract(const Duration(days: 6)),
    end: AppFormatters.nowWib(),
  );
  HppTrenData? _data;
  bool _loading = true;
  String? _error;
  int? _lastDataVersion;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentVersion = context.watch<AuthProvider>().dataVersion;
    if (_lastDataVersion != null && _lastDataVersion != currentVersion) {
      _loadData();
    }
    _lastDataVersion = currentVersion;
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<AuthProvider>().monitoringService.fetchHppTren(
            tanggalMulai: AppFormatters.apiDate(_range.start),
            tanggalSelesai: AppFormatters.apiDate(_range.end),
          );
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _range = picked);
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return StatusErrorCard(message: _error!, onRetry: _loadData);
    }

    final data = _data!;
    final r = data.ringkasan;
    final hasGradeData = data.distribusiGrade.any((g) => g.totalKg > 0);

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Analisis HPP & Grade',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${AppFormatters.displayDate(data.periode.tanggalMulai)} – ${AppFormatters.displayDate(data.periode.tanggalSelesai)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _pickDateRange,
                icon: const Icon(Icons.date_range, size: 16),
                label: const Text('Periode'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 760 ? 4 : 2;
              final itemWidth =
                  (constraints.maxWidth - (10 * (cols - 1))) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: KpiCard(
                      title: 'Rata-rata HPP/kg',
                      value: AppFormatters.rupiah(r.rataRataHppPerKg),
                      icon: Icons.price_check,
                      accentColor: AppTheme.primaryGreen,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: KpiCard(
                      title: 'Total Bersih',
                      value: AppFormatters.kg(r.totalBersihKg),
                      icon: Icons.scale,
                      accentColor: AppTheme.accentAmber,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: KpiCard(
                      title: 'Total Nilai Beli',
                      value: AppFormatters.rupiah(r.totalNilaiPembelian),
                      icon: Icons.account_balance_wallet_outlined,
                      accentColor: AppTheme.secondaryGreen,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: KpiCard(
                      title: 'Total Transaksi',
                      value: '${r.totalTransaksi}',
                      icon: Icons.receipt_outlined,
                      accentColor: Colors.teal,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Distribusi Volume per Grade',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  if (!hasGradeData) ...[
                    SizedBox(
                      height: 170,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            duration: const Duration(milliseconds: 650),
                            curve: Curves.easeOutCubic,
                            PieChartData(
                              sectionsSpace: 0,
                              centerSpaceRadius: 46,
                              sections: [
                                PieChartSectionData(
                                  color: AppTheme.borderSoft,
                                  value: 1,
                                  radius: 36,
                                  showTitle: false,
                                ),
                              ],
                            ),
                          ),
                          const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '0%',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Belum ada data',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ]
                  else ...[
                    SizedBox(
                      height: 190,
                      child: PieChart(
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutCubic,
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 42,
                          sections: data.distribusiGrade.map((g) {
                            final color = AppTheme.colorForGrade(g.namaGrade);
                            return PieChartSectionData(
                              color: color,
                              value: g.totalKg,
                              radius: 52,
                              title: '${g.persentase.toStringAsFixed(1)}%',
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  ...data.distribusiGrade.map((g) {
                    final gradeColor = AppTheme.colorForGrade(g.namaGrade);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: gradeColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${g.namaGrade} (${g.jumlahKarung} karung)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${AppFormatters.kg(g.totalKg)} • ${g.persentase.toStringAsFixed(1)}%',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppFormatters.rupiah(g.totalNilai),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (g.persentase / 100.0).clamp(0.0, 1.0),
                              minHeight: 6,
                              color: gradeColor,
                              backgroundColor: AppTheme.surfaceCream,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tren HPP Harian',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (data.trenHarian.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: Text('Belum ada transaksi pada periode ini.'),
                      ),
                    )
                  else
                    ...data.trenHarian.map(
                      (t) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppFormatters.displayDate(t.tanggal),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${AppFormatters.kg(t.totalKg)} • ${AppFormatters.rupiah(t.totalHarga)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryGreen.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                '${AppFormatters.rupiah(t.hppPerKg)}/kg',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
