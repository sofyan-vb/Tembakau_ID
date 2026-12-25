import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/profil_saas_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/dataset_export_helper.dart';
import '../../widgets/logout_confirm_dialog.dart';
import '../../widgets/status_banner.dart';
import '../../widgets/user_avatar_widget.dart';

class PemilikProfilPage extends StatefulWidget {
  const PemilikProfilPage({super.key});

  @override
  State<PemilikProfilPage> createState() => _PemilikProfilPageState();
}

class _PemilikProfilPageState extends State<PemilikProfilPage> {
  ProfilSaasData? _data;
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
          await context.read<AuthProvider>().monitoringService.fetchProfilSaas();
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

    final data = _data!;
    final saas = data.layananSaas;
    final auth = context.watch<AuthProvider>();
    final currentPhoto = auth.currentUser?.fotoProfil ?? data.pemilik.fotoProfil;
    final ratio = (saas.persentaseKuota / 100.0).clamp(0.0, 1.0);

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatarWidget(
                        fotoProfil: currentPhoto,
                        radius: 30,
                        onDarkBackground: false,
                        showRing: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.pemilik.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '@${data.pemilik.username} • ${data.pemilik.role.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            if (data.pemilik.shift != null)
                              Text(
                                data.pemilik.shift!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    saas.namaGudang,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: saas.statusAktif
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: saas.statusAktif
                                ? Colors.green.shade200
                                : Colors.red.shade200,
                          ),
                        ),
                        child: Text(
                          saas.labelStatus,
                          style: TextStyle(
                            color: saas.statusAktif
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (saas.berlakuHingga != null)
                        Text(
                          'Berlaku s/d ${AppFormatters.displayDate(saas.berlakuHingga!)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      const Text(
                        'Pemakaian Kuota Cloud',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${AppFormatters.number(saas.totalBarisTersimpan)} / ${AppFormatters.number(saas.kuotaBarisMaks)} baris (${saas.persentaseKuota.toStringAsFixed(2)}%)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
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
                      color: saas.persentaseKuota >= 80
                          ? Colors.orange.shade700
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ekspor Dataset Transaksi & BA/SPK',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Unduh dataset bersih untuk audit atau kalibrasi model Decision Tree / Fuzzy-AHP.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            DatasetExportHelper.previewJsonDataset(context),
                        icon: const Icon(Icons.data_object, size: 18),
                        label: const Text('Pratinjau JSON'),
                      ),
                      FilledButton.icon(
                        onPressed: () => DatasetExportHelper.exportCsv(context),
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('Unduh CSV'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade300),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () =>
                  LogoutConfirmHelper.confirmAndLogout(context, auth),
              icon: const Icon(Icons.logout),
              label: const Text('Keluar (Logout)'),
            ),
          ),
        ],
      ),
    );
  }
}
