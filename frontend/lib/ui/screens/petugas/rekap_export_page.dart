import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/rekap_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/dataset_export_helper.dart';
import '../../widgets/nota_preview_dialog.dart';
import '../../widgets/rekap_transaksi_list.dart';
import '../../widgets/status_banner.dart';

class RekapExportPage extends StatefulWidget {
  const RekapExportPage({super.key});

  @override
  State<RekapExportPage> createState() => _RekapExportPageState();
}

class _RekapExportPageState extends State<RekapExportPage> {
  DateTime _selectedDate = AppFormatters.nowWib();
  RekapHarianResponse? _rekap;
  bool _loading = true;
  String? _error;
  int? _lastDataVersion;

  @override
  void initState() {
    super.initState();
    _loadRekap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentVersion = context.watch<AuthProvider>().dataVersion;
    if (_lastDataVersion != null && _lastDataVersion != currentVersion) {
      _loadRekap();
    }
    _lastDataVersion = currentVersion;
  }

  Future<void> _loadRekap() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await context
          .read<AuthProvider>()
          .monitoringService
          .fetchRekapHarian(tanggal: AppFormatters.apiDate(_selectedDate));
      if (!mounted) return;
      setState(() {
        _rekap = res;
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      await _loadRekap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final recentNotas = context.watch<AuthProvider>().recentNotas;

    return RefreshIndicator(
      onRefresh: _loadRekap,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rekap Setoran & Ekspor Dataset',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Tanggal: ${AppFormatters.displayDate(AppFormatters.apiDate(_selectedDate))}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: const Text('Tanggal'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        DatasetExportHelper.previewJsonDataset(context),
                    icon: const Icon(Icons.data_object, size: 16),
                    label: const Text('JSON'),
                  ),
                  FilledButton.icon(
                    onPressed: () => DatasetExportHelper.exportCsv(context),
                    icon: const Icon(Icons.download_outlined, size: 16),
                    label: const Text('Unduh CSV'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            StatusErrorCard(message: _error!, onRetry: _loadRekap)
          else if (_rekap!.data.isEmpty)
            const EmptyStateCard(
              icon: Icons.inbox_outlined,
              title: 'Belum Ada Transaksi',
              subtitle: 'Tidak ada setoran bandol pada tanggal yang dipilih.',
            )
          else ...[
            Card(
              color: AppTheme.primaryGreen,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Harian',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          '${_rekap!.totalTransaksi} transaksi • ${AppFormatters.kg(_rekap!.totalBersihKg)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      AppFormatters.rupiah(_rekap!.totalHarga),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            ..._rekap!.data.map(
              (row) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryGreen.withValues(
                          alpha: 0.12,
                        ),
                        child: Text(
                          '${row.jumlahTransaksi}',
                          style: const TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${row.namaBandol} (${row.barcodeId})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${row.jumlahTransaksi} transaksi • ${AppFormatters.kg(row.totalBersihKg)}',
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
                        AppFormatters.rupiah(row.totalHarga),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            RekapTransaksiList(
              items: _rekap!.daftarTransaksi,
              onDeleted: _loadRekap,
            ),
          ],
          if (recentNotas.isNotEmpty) ...[
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nota Transaksi Terakhir (Sesi Perangkat Ini)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...recentNotas.map(
                      (n) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.receipt_long,
                              color: AppTheme.primaryGreen,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${n.noNota} • ${n.namaBandol}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.rupiah(n.totalHarga),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (_) => NotaPreviewDialog(
                                    idTransaksi: n.idTransaksi,
                                  ),
                                );
                              },
                              child: const Text('Buka'),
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
        ],
      ),
    );
  }
}
