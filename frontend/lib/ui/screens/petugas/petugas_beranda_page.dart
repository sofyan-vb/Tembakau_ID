import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/beranda_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/dashboard_hero_layout.dart';
import '../../widgets/profile_detail_popup.dart';
import '../../widgets/seven_day_chart.dart';
import '../../widgets/status_banner.dart';

class PetugasBerandaPage extends StatefulWidget {
  final VoidCallback? onTapProfile;

  const PetugasBerandaPage({super.key, this.onTapProfile});

  @override
  State<PetugasBerandaPage> createState() => _PetugasBerandaPageState();
}

class _PetugasBerandaPageState extends State<PetugasBerandaPage> {
  BerandaData? _data;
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
      final result =
          await context.read<AuthProvider>().berandaService.fetchBeranda();
      if (!mounted) return;
      setState(() {
        _data = result;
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return StatusErrorCard(message: _error!, onRetry: _loadData);
    }

    final authUser = context.watch<AuthProvider>().currentUser;
    final data = _data!;
    final kpi = data.ringkasanHariIni;

    return DashboardHeroLayout(
      userName: data.user.nama,
      userSubtitle: data.user.shift ?? 'Shift Aktif',
      userFotoProfil: authUser?.fotoProfil ?? data.user.fotoProfil,
      roleBadge: 'PETUGAS',
      headlineLabel: 'Nilai Pembelian Hari Ini',
      headlineValue: AppFormatters.rupiah(kpi.totalNilaiPembelian),
      innerCardTitle: 'Pos Timbang TembakauID',
      innerCardSubtitle: 'Potongan karung otomatis -2 kg/karung',
      innerCardBadge: 'AKTIF',
      onTapProfile: widget.onTapProfile ?? () => ProfileDetailPopup.show(context),
      onRefresh: _loadData,
      stripMetrics: [
        HeroStripMetric(
          label: 'Tonase Bersih',
          value: AppFormatters.kg(kpi.totalTonaseKg),
        ),
        HeroStripMetric(
          label: 'Mitra Bandol',
          value: '${kpi.jumlahBandol} Mitra',
        ),
        HeroStripMetric(
          label: 'Est. HPP/kg',
          value: AppFormatters.rupiah(kpi.estimasiHppPerKg),
        ),
      ],
      bodyChildren: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Grafik Setoran 7 Hari Terakhir (kg bersih)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Menampilkan tren harian (zero-filled bila tidak ada transaksi).',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 14),
                SevenDayChart(items: data.grafik7Hari),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
