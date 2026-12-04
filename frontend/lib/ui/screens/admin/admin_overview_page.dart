import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/admin_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/dashboard_hero_layout.dart';
import '../../widgets/profile_detail_popup.dart';
import '../../widgets/status_banner.dart';

class AdminOverviewPage extends StatefulWidget {
  final VoidCallback? onTapProfile;

  const AdminOverviewPage({super.key, this.onTapProfile});

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  AdminOverviewData? _data;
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
      final res =
          await context.read<AuthProvider>().adminService.fetchOverview();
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

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return StatusErrorCard(message: _error!, onRetry: _loadData);
    }

    final user = context.watch<AuthProvider>().currentUser!;
    final data = _data!;
    final s = data.ringkasanSistem;
    final saas = data.layananSaas;
    final ratio = (saas.persentaseKuota / 100.0).clamp(0.0, 1.0);

    return DashboardHeroLayout(
      userName: user.nama,
      userSubtitle: 'Administrator Sistem • ${user.shift ?? "Full Access"}',
      userFotoProfil: user.fotoProfil,
      roleBadge: 'ADMIN',
      headlineLabel: 'Pengguna Aktif Sistem',
      headlineValue: '${s.penggunaAktif} / ${s.totalPengguna} Akun',
      innerCardTitle: saas.namaGudang,
      innerCardSubtitle:
          '${saas.namaPaket}${saas.berlakuHingga != null ? " • s/d ${AppFormatters.displayDate(saas.berlakuHingga!)}" : ""}',
      innerCardBadge: saas.statusAktif ? 'AKTIF' : 'NONAKTIF',
      onTapProfile: widget.onTapProfile ?? () => ProfileDetailPopup.show(context),
      onRefresh: _loadData,
      stripMetrics: [
        HeroStripMetric(label: 'Pemilik', value: '${s.jumlahPemilik} Akun'),
        HeroStripMetric(label: 'Petugas', value: '${s.jumlahPetugas} Akun'),
        HeroStripMetric(label: 'Transaksi', value: '${s.totalTransaksi} Nota'),
      ],
      bodyChildren: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan Kuota & Data Gudang',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    const Text(
                      'Kuota Baris Database',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${AppFormatters.number(saas.totalBarisTersimpan)} / ${AppFormatters.number(saas.kuotaBarisMaks)} (${saas.persentaseKuota.toStringAsFixed(2)}%)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    backgroundColor: Colors.grey.shade200,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Admin: ${s.jumlahAdmin} • Mitra Bandol: ${s.totalBandol} • Transaksi: ${s.totalTransaksi}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
