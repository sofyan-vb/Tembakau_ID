import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/label_karung_model.dart';
import '../../../models/master_grade_model.dart';
import '../../../models/mitra_bandol_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/detail_info_row.dart';
import '../../widgets/label_barcode_dialog.dart';
import '../../widgets/status_banner.dart';
import '../../widgets/tambah_bandol_dialog.dart';

class AdminBarcodePage extends StatefulWidget {
  const AdminBarcodePage({super.key});

  @override
  State<AdminBarcodePage> createState() => _AdminBarcodePageState();
}

class _AdminBarcodePageState extends State<AdminBarcodePage> {
  final _formKey = GlobalKey<FormState>();
  final _hargaCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  List<MitraBandol> _bandols = [];
  List<MasterGrade> _grades = [];
  List<LabelKarungItem> _labels = [];

  int? _selectedBandolId;
  String? _selectedKodeTali;
  String _statusFilter = 'ALL';

  bool _includeMutu = false;
  int _c1Warna = 4;
  int _c2Kekeringan = 4;
  int _c3Aroma = 4;
  int _c4Kerapian = 4;

  bool _loading = true;
  bool _creating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _hargaCtrl.dispose();
    _catatanCtrl.dispose();
    _searchCtrl.dispose();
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
        auth.posTimbangService.fetchBandol(),
        auth.posTimbangService.fetchMasterGrades(),
        auth.adminService.fetchLabels(
          status: _statusFilter,
          query: _searchCtrl.text,
        ),
      ]);

      if (!mounted) return;
      final bandols = results[0] as List<MitraBandol>;
      final grades = results[1] as List<MasterGrade>;
      final labels = results[2] as List<LabelKarungItem>;

      setState(() {
        _bandols = bandols;
        _grades = grades;
        _labels = labels;

        if (_selectedBandolId == null && bandols.isNotEmpty) {
          _selectedBandolId = bandols.first.id;
        } else if (!bandols.any((b) => b.id == _selectedBandolId)) {
          _selectedBandolId = bandols.isNotEmpty ? bandols.first.id : null;
        }

        if (_selectedKodeTali == null && grades.isNotEmpty) {
          _selectedKodeTali = grades.first.kodeTali;
          _hargaCtrl.text = grades.first.hargaPerKg.toString();
        }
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

  Future<void> _reloadLabelsOnly() async {
    final auth = context.read<AuthProvider>();
    try {
      final list = await auth.adminService.fetchLabels(
        status: _statusFilter,
        query: _searchCtrl.text,
      );
      if (!mounted) return;
      setState(() => _labels = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        title: 'Gagal Memuat Label',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  Future<void> _openTambahBandol() async {
    final created = await showDialog<MitraBandol>(
      context: context,
      builder: (_) => const TambahBandolDialog(),
    );
    if (created != null && mounted) {
      setState(() {
        _bandols = [created, ..._bandols];
        _selectedBandolId = created.id;
      });
      AppToast.show(
        context,
        title: 'Mitra Ditambahkan',
        message: '${created.namaBandol} (${created.barcodeId}) siap dipilih.',
        type: ToastType.success,
      );
    }
  }

  Future<void> _createBarcode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBandolId == null) {
      AppToast.show(
        context,
        title: 'Mitra Bandol Kosong',
        message: 'Tambahkan atau pilih mitra bandol terlebih dahulu.',
        type: ToastType.warning,
      );
      return;
    }
    if (_selectedKodeTali == null) {
      AppToast.show(
        context,
        title: 'Grade Belum Dipilih',
        message: 'Pilih kode tali / grade tembakau terlebih dahulu.',
        type: ToastType.warning,
      );
      return;
    }

    final harga = int.tryParse(_hargaCtrl.text.trim());

    setState(() => _creating = true);
    final auth = context.read<AuthProvider>();
    try {
      final created = await auth.adminService.createLabel(
        idBandol: _selectedBandolId!,
        kodeTali: _selectedKodeTali!,
        hargaPerKg: harga,
        c1Warna: _includeMutu ? _c1Warna : null,
        c2Kekeringan: _includeMutu ? _c2Kekeringan : null,
        c3Aroma: _includeMutu ? _c3Aroma : null,
        c4Kerapian: _includeMutu ? _c4Kerapian : null,
        catatan: _catatanCtrl.text,
      );

      if (!mounted) return;
      setState(() {
        _creating = false;
        _labels = [created, ..._labels];
        _catatanCtrl.clear();
      });

      await AppToast.show(
        context,
        title: 'Barcode Berhasil Dibuat',
        message:
            'Kode ${created.kodeLabel} (${created.bandol.namaBandol} • ${created.kodeTali}) siap ditempel & di-scan di bagian timbangan.',
        type: ToastType.success,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => LabelBarcodeDialog(label: created),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      AppToast.show(
        context,
        title: 'Gagal Membuat Barcode',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  Future<void> _deleteLabel(LabelKarungItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Stiker Barcode?'),
        content: Text(
          'Label ${item.kodeLabel} (${item.bandol.namaBandol} • ${item.kodeTali}) akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<AuthProvider>().adminService.deleteLabel(item.id);
      if (!mounted) return;
      setState(() {
        _labels = _labels.where((e) => e.id != item.id).toList();
      });
      AppToast.show(
        context,
        title: 'Label Dihapus',
        message: 'Label ${item.kodeLabel} telah dihapus.',
        type: ToastType.success,
        iconKind: MessageIconKind.delete,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        title: 'Gagal Menghapus',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  Widget _mutuStepper(String label, int val, ValueChanged<int> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        DropdownButton<int>(
          value: val,
          items: [1, 2, 3, 4, 5]
              .map((v) => DropdownMenuItem(value: v, child: Text('Skor $v')))
              .toList(),
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ],
    );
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
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.qr_code_2_rounded,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Buat Barcode Karung Tembakau',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Tempel pada tembakau lolos seleksi. Berat diisi saat scan di bagian timbangan.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            isExpanded: true,
                            initialValue: _bandols.any(
                                  (b) => b.id == _selectedBandolId,
                                )
                                ? _selectedBandolId
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Mitra Bandol',
                            ),
                            items: _bandols
                                .map(
                                  (b) => DropdownMenuItem(
                                    value: b.id,
                                    child: Text(
                                      '${b.namaBandol} (${b.barcodeId})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _selectedBandolId = val),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Tambah Mitra Bandol',
                          onPressed: _openTambahBandol,
                          icon: const Icon(Icons.person_add_alt_1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _grades.any(
                            (g) => g.kodeTali == _selectedKodeTali,
                          )
                          ? _selectedKodeTali
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Kode Tali / Master Grade',
                      ),
                      items: _grades
                          .map(
                            (g) => DropdownMenuItem(
                              value: g.kodeTali,
                              child: Text(
                                '${g.kodeTali} • ${g.namaGrade} (${AppFormatters.rupiah(g.hargaPerKg)}/kg)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        final g = _grades.firstWhere((e) => e.kodeTali == val);
                        setState(() {
                          _selectedKodeTali = g.kodeTali;
                          _hargaCtrl.text = g.hargaPerKg.toString();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _hargaCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Harga Acuan / kg (Rp) *',
                      ),
                      validator: (v) {
                        final parsed = int.tryParse((v ?? '').trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Harga wajib > 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _catatanCtrl,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: 'Catatan Karung (opsional)',
                        hintText: 'Contoh: Karung baris 1 / kualitas daun atas',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Sertakan Skor Mutu Awal (C1–C4)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Opsional: otomatis terbawa ke Pos Timbang',
                        style: TextStyle(fontSize: 11.5),
                      ),
                      value: _includeMutu,
                      onChanged: (v) => setState(() => _includeMutu = v),
                    ),
                    if (_includeMutu)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderSoft),
                        ),
                        child: Column(
                          children: [
                            _mutuStepper(
                              'C1 Warna (35%)',
                              _c1Warna,
                              (v) => setState(() => _c1Warna = v),
                            ),
                            _mutuStepper(
                              'C2 Kekeringan (30%)',
                              _c2Kekeringan,
                              (v) => setState(() => _c2Kekeringan = v),
                            ),
                            _mutuStepper(
                              'C3 Aroma (20%)',
                              _c3Aroma,
                              (v) => setState(() => _c3Aroma = v),
                            ),
                            _mutuStepper(
                              'C4 Kerapian (15%)',
                              _c4Kerapian,
                              (v) => setState(() => _c4Kerapian = v),
                            ),
                          ],
                        ),
                      ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceCream,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSoft),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppTheme.primaryGreen,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Alur gudang: cetak & tempel stiker setelah seleksi, lalu scan di Pos Timbang untuk menginput berat hasil timbang (-2 kg tara otomatis dihitung saat simpan).',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _creating ? null : _createBarcode,
                        icon: _creating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.qr_code_rounded),
                        label: const Text('Buat & Cetak Barcode'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daftar Stiker Barcode Terbuat',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final opt in [
                        ('ALL', 'Semua'),
                        ('TERSEDIA', 'Siap Timbang'),
                        ('TERPAKAI', 'Sudah Dipakai'),
                      ])
                        ChoiceChip(
                          label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
                          selected: _statusFilter == opt.$1,
                          onSelected: (_) {
                            setState(() => _statusFilter = opt.$1);
                            _reloadLabelsOnly();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchCtrl,
                    onSubmitted: (_) => _reloadLabelsOnly(),
                    decoration: InputDecoration(
                      labelText: 'Cari kode label, bandol, atau kode tali',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: _reloadLabelsOnly,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_labels.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Belum ada stiker barcode pada filter ini.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                    )
                  else
                    ..._labels.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFBF9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderSoft),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.kodeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppTheme.primaryGreenDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (item.isTersedia
                                              ? AppTheme.gradeAColor
                                              : AppTheme.accentAmber)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      item.isTersedia
                                          ? 'SIAP TIMBANG'
                                          : 'TERPAKAI${item.noNota != null ? " • ${item.noNota}" : ""}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: item.isTersedia
                                            ? AppTheme.gradeAColor
                                            : Colors.orange.shade900,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DetailInfoRow(
                              label: 'Mitra Bandol',
                              value:
                                  '${item.bandol.namaBandol} (${item.bandol.barcodeId})',
                              labelWidth: 96,
                            ),
                            if (item.bandol.asalDaerah != null &&
                                item.bandol.asalDaerah!.isNotEmpty)
                              DetailInfoRow(
                                label: 'Asal Daerah',
                                value: item.bandol.asalDaerah!,
                                labelWidth: 96,
                              ),
                            DetailInfoRow(
                              label: 'Grade / Tali',
                              value: '${item.kodeTali} • ${item.namaGrade}',
                              labelWidth: 96,
                            ),
                            DetailInfoRow(
                              label: 'Harga / kg',
                              value: '${AppFormatters.rupiah(item.hargaPerKg)} / kg',
                              labelWidth: 96,
                            ),
                            DetailInfoRow(
                              label: item.hasBerat ? 'Hasil Timbang' : 'Status Berat',
                              value: item.hasBerat
                                  ? '${AppFormatters.kg(item.beratKotorKg!)} kotor -> ${AppFormatters.kg(item.beratBersihKg ?? 0)} bersih (${AppFormatters.rupiah(item.subtotal ?? 0)})'
                                  : 'Belum ditimbang (siap scan)',
                              highlight: item.hasBerat,
                              labelWidth: 96,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) =>
                                          LabelBarcodeDialog(label: item),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.qr_code_2_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Lihat / Cetak'),
                                ),
                                if (item.isTersedia)
                                  TextButton.icon(
                                    onPressed: () => _deleteLabel(item),
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: Colors.red.shade700,
                                    ),
                                    label: Text(
                                      'Hapus',
                                      style: TextStyle(
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ),
                              ],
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
