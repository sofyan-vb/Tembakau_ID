import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/master_grade_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/status_banner.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _gudangCtrl = TextEditingController();
  final _paketCtrl = TextEditingController();
  final _kuotaCtrl = TextEditingController();
  final _berlakuCtrl = TextEditingController();
  bool _statusAktif = true;

  List<MasterGrade> _grades = [];
  bool _loading = true;
  bool _savingSaas = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _gudangCtrl.dispose();
    _paketCtrl.dispose();
    _kuotaCtrl.dispose();
    _berlakuCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    try {
      final results = await Future.wait([
        auth.adminService.fetchOverview(),
        auth.posTimbangService.fetchMasterGrades(),
      ]);
      if (!mounted) return;
      final overview = results[0] as dynamic;
      final saas = overview.layananSaas;
      _gudangCtrl.text = saas.namaGudang;
      _paketCtrl.text = saas.namaPaket;
      _kuotaCtrl.text = saas.kuotaBarisMaks.toString();
      _berlakuCtrl.text = saas.berlakuHingga ?? AppFormatters.apiDate(DateTime.now().add(const Duration(days: 365)));
      _statusAktif = saas.statusAktif;

      setState(() {
        _grades = results[1] as List<MasterGrade>;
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

  Future<void> _pickExpiryDate() async {
    final initial =
        DateTime.tryParse(_berlakuCtrl.text) ??
        DateTime.now().add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _berlakuCtrl.text = AppFormatters.apiDate(picked));
    }
  }

  Future<void> _saveSaas() async {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _savingSaas = true);

    final auth = context.read<AuthProvider>();
    try {
      await auth.adminService.updateSaas(
        namaGudang: _gudangCtrl.text,
        namaPaket: _paketCtrl.text,
        statusAktif: _statusAktif,
        kuotaBarisMaks: int.parse(_kuotaCtrl.text.trim()),
        berlakuHingga: _berlakuCtrl.text,
      );
      if (!mounted) return;
      auth.notifyDataChanged();
      setState(() => _savingSaas = false);
      AppToast.show(
        context,
        title: 'Pengaturan SaaS Tersimpan',
        message: 'Status akses gudang & kuota telah diperbarui.',
        type: ToastType.success,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _savingSaas = false);
      AppToast.show(
        context,
        title: 'Gagal Menyimpan SaaS',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  Future<void> _editGrade(MasterGrade grade) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _EditGradeDialog(grade: grade),
    );
    if (updated == true && mounted) {
      context.read<AuthProvider>().notifyDataChanged();
      await _loadAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return StatusErrorCard(message: _error!, onRetry: _loadAll);
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pengaturan Paket SaaS & Akses Gudang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelola status langganan, nama gudang pemilik, batas kuota baris, dan masa aktif.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _gudangCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Gudang',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama gudang wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _paketCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Paket SaaS',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama paket wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _kuotaCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Kuota Baris Maks',
                            ),
                            validator: (v) {
                              final numVal = int.tryParse(v ?? '');
                              if (numVal == null || numVal < 100) {
                                return 'Min 100';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _berlakuCtrl,
                            readOnly: true,
                            onTap: _pickExpiryDate,
                            decoration: const InputDecoration(
                              labelText: 'Berlaku Hingga',
                              suffixIcon: Icon(Icons.calendar_today, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Status Langganan SaaS Aktif'),
                      value: _statusAktif,
                      onChanged: (v) => setState(() => _statusAktif = v),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _savingSaas ? null : _saveSaas,
                        icon: _savingSaas
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: const Text('Simpan Pengaturan SaaS'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Referensi Harga Master Grade',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Harga baku per kg yang otomatis terisi pada Pos Timbang Petugas.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  ..._grades.map(
                    (g) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.colorForGrade(g.namaGrade)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              g.kodeTali,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: AppTheme.colorForGrade(g.namaGrade),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${g.namaGrade} • ${AppFormatters.rupiah(g.hargaPerKg)}/kg',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (g.keterangan != null)
                                  Text(
                                    g.keterangan!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Ubah harga grade',
                            onPressed: () => _editGrade(g),
                            icon: const Icon(Icons.edit_outlined),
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

class _EditGradeDialog extends StatefulWidget {
  final MasterGrade grade;

  const _EditGradeDialog({required this.grade});

  @override
  State<_EditGradeDialog> createState() => _EditGradeDialogState();
}

class _EditGradeDialogState extends State<_EditGradeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _hargaCtrl;
  late final TextEditingController _ketCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.grade.namaGrade);
    _hargaCtrl = TextEditingController(
      text: widget.grade.hargaPerKg.toString(),
    );
    _ketCtrl = TextEditingController(text: widget.grade.keterangan ?? '');
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _ketCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);

    final admin = context.read<AuthProvider>().adminService;
    try {
      await admin.updateMasterGrade(
        id: widget.grade.id,
        namaGrade: _namaCtrl.text,
        hargaPerKg: int.parse(_hargaCtrl.text.trim()),
        keterangan: _ketCtrl.text,
      );
      if (!mounted) return;
      AppToast.show(
        context,
        title: 'Harga Grade Diperbarui',
        message:
            '${widget.grade.kodeTali} sekarang ${AppFormatters.rupiah(int.parse(_hargaCtrl.text.trim()))}/kg.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppToast.show(
        context,
        title: 'Gagal Memperbarui Grade',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Ubah Harga ${widget.grade.kodeTali}'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Grade *'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama grade wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hargaCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga Baku / kg (Rp) *',
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    if (n == null || n < 1000) {
                      return 'Minimal Rp 1.000';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ketCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Keterangan'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
