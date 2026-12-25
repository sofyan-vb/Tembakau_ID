import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/label_karung_model.dart';
import '../../../models/master_grade_model.dart';
import '../../../models/mitra_bandol_model.dart';
import '../../../models/transaksi_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/barcode_camera_scanner_page.dart';
import '../../widgets/detail_info_row.dart';
import '../../widgets/live_clock_badge.dart';
import '../../widgets/nota_preview_dialog.dart';
import '../../widgets/spk_ba_dialog.dart';
import '../../widgets/tambah_bandol_dialog.dart';

class PosTimbangPage extends StatefulWidget {
  final Future<String?> Function(BuildContext context)? cameraScannerOverride;

  const PosTimbangPage({super.key, this.cameraScannerOverride});

  @override
  State<PosTimbangPage> createState() => _PosTimbangPageState();
}

class _PosTimbangPageState extends State<PosTimbangPage> {
  int _step = 0;

  final _searchCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _barcodeFocus = FocusNode();
  List<MitraBandol> _bandols = [];
  bool _loadingBandol = true;
  bool _scanningBarcode = false;
  MitraBandol? _selectedBandol;

  List<MasterGrade> _grades = [];
  bool _loadingGrades = true;
  final List<_KarungRowControllers> _rows = [];
  bool _userEditedRows = false;
  bool _submittingTx = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _barcodeCtrl.dispose();
    _barcodeFocus.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([_fetchBandols(), _fetchGrades()]);
    if (mounted && _rows.isEmpty && _grades.isNotEmpty) {
      _addKarungRow();
    }
  }

  Future<void> _fetchBandols({String? query}) async {
    setState(() => _loadingBandol = true);
    try {
      final list = await context
          .read<AuthProvider>()
          .posTimbangService
          .fetchBandol(query: query);
      if (!mounted) return;
      setState(() {
        _bandols = list;
        _loadingBandol = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingBandol = false);
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _fetchGrades() async {
    setState(() => _loadingGrades = true);
    try {
      final grades = await context
          .read<AuthProvider>()
          .posTimbangService
          .fetchMasterGrades();
      if (!mounted) return;
      setState(() {
        _grades = grades;
        _loadingGrades = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingGrades = false);
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _openCameraScanner() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final scanned = widget.cameraScannerOverride != null
        ? await widget.cameraScannerOverride!(context)
        : await BarcodeCameraScannerPage.scan(context);
    if (scanned == null || !mounted) return;
    final clean = scanned.trim();
    if (clean.isEmpty) return;

    setState(() {
      _barcodeCtrl.text = clean;
    });
    await _scanBarcode();
  }

  Future<void> _scanBarcode() async {
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) {
      _showSnack(
        'Masukkan atau scan barcode mitra / karung terlebih dahulu.',
        type: ToastType.warning,
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _scanningBarcode = true);
    final posService = context.read<AuthProvider>().posTimbangService;
    final upper = code.toUpperCase();

    try {
      if (upper.startsWith('BND-')) {
        final bandol = await posService.scanBandol(code);
        if (!mounted) return;
        setState(() {
          _selectedBandol = bandol;
          _scanningBarcode = false;
          _step = 1;
        });
        _showSnack(
          'Mitra ditemukan: ${bandol.namaBandol} (${bandol.barcodeId})',
          type: ToastType.success,
        );
        return;
      }

      LabelKarungItem? label;
      try {
        label = await posService.scanLabelKarung(code);
      } on ApiException catch (e) {
        if (e.statusCode != 404 || upper.startsWith('KRN-')) {
          rethrow;
        }
      }

      if (label != null) {
        if (!mounted) return;
        await _applyScannedLabel(label);
        return;
      }

      final bandol = await posService.scanBandol(code);
      if (!mounted) return;
      setState(() {
        _selectedBandol = bandol;
        _scanningBarcode = false;
        _step = 1;
      });
      _showSnack(
        'Mitra ditemukan: ${bandol.namaBandol} (${bandol.barcodeId})',
        type: ToastType.success,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _scanningBarcode = false);
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _applyScannedLabel(LabelKarungItem label) async {
    if (_rows.any((r) => r.idLabelKarung == label.id)) {
      setState(() => _scanningBarcode = false);
      _showSnack(
        'Stiker ${label.kodeLabel} sudah masuk di daftar timbang ini.',
        type: ToastType.warning,
      );
      return;
    }

    final hasLabeledForOtherBandol = _selectedBandol != null &&
        _selectedBandol!.id != label.bandol.id &&
        _rows.any((r) => r.idLabelKarung != null);

    if (hasLabeledForOtherBandol) {
      setState(() => _scanningBarcode = false);
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ganti Mitra Bandol?'),
          content: Text(
            'Stiker ${label.kodeLabel} terdaftar untuk ${label.bandol.namaBandol}, berbeda dari bandol aktif (${_selectedBandol!.namaBandol}). Ganti daftar ke mitra baru?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Ganti Mitra'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      for (final r in _rows) {
        r.dispose();
      }
      _rows.clear();
    }

    final newRow = _KarungRowControllers.fromLabel(label);
    setState(() {
      if (!_bandols.any((b) => b.id == label.bandol.id)) {
        _bandols = [label.bandol, ..._bandols];
      }
      _selectedBandol = label.bandol;

      final canReplacePlaceholder = _rows.length == 1 &&
          _rows.first.idLabelKarung == null &&
          !_userEditedRows;
      if (canReplacePlaceholder) {
        _rows.first.dispose();
        _rows[0] = newRow;
      } else {
        _rows.add(newRow);
      }

      _scanningBarcode = false;
      _step = 1;
      _barcodeCtrl.clear();
    });

    await AppToast.show(
      context,
      message: label.hasBerat
          ? 'Stiker ${label.kodeLabel} dimuat: ${label.bandol.namaBandol} • ${label.kodeTali} (${AppFormatters.kg(label.beratKotorKg!)} kotor).'
          : 'Stiker ${label.kodeLabel} dimuat: ${label.bandol.namaBandol} • ${label.kodeTali}. Silakan input berat hasil timbang (kg).',
      type: ToastType.success,
    );
    if (mounted && !label.hasBerat) {
      newRow.beratFocus.requestFocus();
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
        _selectedBandol = created;
        _step = 1;
      });
      context.read<AuthProvider>().notifyDataChanged();
      _showSnack(
        'Mitra baru ${created.namaBandol} (${created.barcodeId}) ditambahkan.',
        type: ToastType.success,
      );
    }
  }

  bool get _hasLockedSticker => _rows.any((r) => r.idLabelKarung != null);

  void _addKarungRow() {
    final defaultGrade = _grades.isNotEmpty ? _grades.first : null;
    setState(() {
      if (_rows.isNotEmpty) {
        _userEditedRows = true;
      }
      _rows.add(
        _KarungRowControllers(
          kodeTali: defaultGrade?.kodeTali ?? 'TL-A01',
          hargaPerKg: defaultGrade?.hargaPerKg ?? 70000,
          beratKotorKg: 52.0,
        ),
      );
    });
  }

  void _removeKarungRow(int index) {
    if (_rows.length <= 1) {
      if (_rows.first.idLabelKarung != null) {
        final defaultGrade = _grades.isNotEmpty ? _grades.first : null;
        setState(() {
          _rows.first.dispose();
          _rows[0] = _KarungRowControllers(
            kodeTali: defaultGrade?.kodeTali ?? 'TL-A01',
            hargaPerKg: defaultGrade?.hargaPerKg ?? 70000,
            beratKotorKg: 52.0,
          );
          _userEditedRows = false;
          _selectedBandol = null;
          _step = 0;
        });
        _showSnack(
          'Stiker karung dibatalkan. Silakan scan stiker lain.',
          type: ToastType.info,
        );
        return;
      }
      _showSnack('Minimal harus ada 1 baris karung.', type: ToastType.warning);
      return;
    }
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _openSpkBaDialog(int index) async {
    final row = _rows[index];
    final result = await showDialog<SpkBaEvaluationSelection>(
      context: context,
      builder: (_) => SpkBaDialog(initialMutu: row.penilaianMutu),
    );
    if (result == null || !mounted) return;

    final matchedGrade = _grades.where(
      (g) => g.namaGrade.toLowerCase() == result.recommendedGrade.toLowerCase(),
    );

    setState(() {
      if (matchedGrade.isNotEmpty) {
        final grade = matchedGrade.first;
        row.kodeTali = grade.kodeTali;
        row.namaGrade = grade.namaGrade;
        row.hargaPerKg = grade.hargaPerKg;
      } else {
        row.hargaPerKg = result.recommendedPricePerKg;
      }
      row.penilaianMutu = result.penilaianMutu;
    });
    _showSnack(
      'Rekomendasi ${result.recommendedGrade} diterapkan ke Karung #${index + 1}.',
      type: ToastType.info,
    );
  }

  Future<void> _submitTransaksi() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final bandol = _selectedBandol;
    if (bandol == null) {
      _showSnack('Pilih mitra bandol pada Langkah 1.', type: ToastType.warning);
      setState(() => _step = 0);
      return;
    }

    final items = <KarungDraftItem>[];
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final berat = double.tryParse(row.beratCtrl.text.replaceAll(',', '.'));
      final harga = row.hargaPerKg;

      if (berat == null || berat <= AppConfig.beratKotorMinimumKg) {
        _showSnack(
          'Karung #${i + 1}: Berat kotor harus lebih besar dari 2 kg.',
          type: ToastType.warning,
        );
        return;
      }
      if (harga <= 0) {
        _showSnack(
          'Karung #${i + 1}: Harga per kg harus lebih besar dari 0.',
          type: ToastType.warning,
        );
        return;
      }

      items.add(
        KarungDraftItem(
          idLabelKarung: row.idLabelKarung,
          kodeLabel: row.kodeLabel,
          kodeTali: row.kodeTali,
          hargaPerKg: harga,
          beratKotorKg: berat,
          penilaianMutu: row.penilaianMutu,
        ),
      );
    }

    setState(() => _submittingTx = true);
    final auth = context.read<AuthProvider>();

    try {
      final res = await auth.posTimbangService.submitTransaksi(
        idBandol: bandol.id,
        items: items,
      );
      await auth.recordRecentNota(res);
      if (!mounted) return;

      final hadStickers = items.any((e) => e.idLabelKarung != null);
      setState(() {
        _submittingTx = false;
        _userEditedRows = false;
        for (final r in _rows) {
          r.dispose();
        }
        _rows.clear();
        if (_grades.isNotEmpty) {
          _addKarungRow();
        }
        if (hadStickers) {
          _selectedBandol = null;
          _step = 0;
        }
      });

      await AppToast.show(
        context,
        title: 'Transaksi Tersimpan',
        message:
            'Nota ${res.noNota} tersimpan (${AppFormatters.kg(res.totalBersihKg)} • ${AppFormatters.rupiah(res.totalHarga)})',
        type: ToastType.success,
      );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => NotaPreviewDialog(idTransaksi: res.idTransaksi),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submittingTx = false);
      _showSnack(e.message, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submittingTx = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  void _showSnack(
    String message, {
    bool isError = false,
    ToastType? type,
  }) {
    AppToast.show(
      context,
      message: message,
      type: type ?? (isError ? ToastType.error : ToastType.info),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: Colors.white,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('1. Identifikasi Bandol'),
                    selected: _step == 0,
                    onSelected: _hasLockedSticker
                        ? null
                        : (_) => setState(() => _step = 0),
                  ),
                  ChoiceChip(
                    label: const Text('2. Timbang & SPK'),
                    selected: _step == 1,
                    onSelected: _selectedBandol != null
                        ? (_) => setState(() => _step = 1)
                        : null,
                  ),
                ],
              ),
              if (_selectedBandol != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_user,
                          size: 15,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${_selectedBandol!.namaBandol} (${_selectedBandol!.barcodeId})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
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
        const Divider(height: 1),
        Expanded(
          child: _step == 0 ? _buildStep1() : _buildStep2(),
        ),
      ],
    );
  }

  Widget _buildStep1() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scan Barcode / QR Kartu Mitra',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketik manual kode mitra / stiker karung, pakai scanner USB, atau tekan ikon kamera untuk scan barcode/QR (contoh: BND-0824 atau KRN-...).',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 420;
                    final barcodeField = TextField(
                      controller: _barcodeCtrl,
                      focusNode: _barcodeFocus,
                      onSubmitted: (_) => _scanBarcode(),
                      decoration: InputDecoration(
                        labelText: 'Barcode ID Mitra Bandol',
                        hintText: 'Contoh: BND-0824 atau KRN-...',
                        prefixIcon: const Icon(Icons.qr_code_scanner),
                        suffixIcon: IconButton(
                          tooltip: 'Buka Kamera Scan Barcode',
                          onPressed:
                              _scanningBarcode ? null : _openCameraScanner,
                          icon: const Icon(
                            Icons.camera_alt_rounded,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                      ),
                    );
                    final scanButton = FilledButton.icon(
                      onPressed: _scanningBarcode ? null : _scanBarcode,
                      icon: _scanningBarcode
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.search),
                      label: Text(narrow ? 'Cari / Scan Barcode' : 'Cari / Scan'),
                    );

                    if (narrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          barcodeField,
                          const SizedBox(height: 10),
                          scanButton,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: barcodeField),
                        const SizedBox(width: 10),
                        scanButton,
                      ],
                    );
                  },
                ),
              ],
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
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 10,
                  spacing: 10,
                  children: [
                    Text(
                      'Daftar Mitra Bandol',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openTambahBandol,
                      icon: const Icon(Icons.person_add_alt_1, size: 18),
                      label: const Text('Tambah Mitra'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onSubmitted: (val) => _fetchBandols(query: val),
                  decoration: InputDecoration(
                    labelText: 'Cari nama, barcode, atau daerah',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: () => _fetchBandols(query: _searchCtrl.text),
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (_loadingBandol)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_bandols.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.group_add_outlined,
                            size: 40,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Belum ada data mitra bandol.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tambahkan mitra baru terlebih dahulu sebelum menimbang.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _openTambahBandol,
                            icon: const Icon(Icons.person_add_alt_1, size: 18),
                            label: const Text('Tambah Mitra Pertama'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _bandols.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final b = _bandols[idx];
                      final isSelected = _selectedBandol?.id == b.id;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppTheme.primaryGreen.withValues(
                                alpha: 0.12,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.namaBandol,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? AppTheme.primaryGreen
                                          : null,
                                    ),
                                  ),
                                  Text(
                                    '${b.barcodeId} • ${b.asalDaerah ?? "-"}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  if (b.noHp != null && b.noHp!.isNotEmpty)
                                    Text(
                                      b.noHp!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _selectedBandol = b;
                                  _step = 1;
                                });
                              },
                              child: const Text('Pilih'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    if (_loadingGrades) {
      return const Center(child: CircularProgressIndicator());
    }

    var previewKotor = 0.0;
    var previewPotongan = 0.0;
    var previewBersih = 0.0;
    var previewTotal = 0;

    for (final row in _rows) {
      final berat = double.tryParse(row.beratCtrl.text.replaceAll(',', '.')) ?? 0;
      final harga = row.hargaPerKg;
      if (berat > AppConfig.beratKotorMinimumKg) {
        final bersih = berat - AppConfig.potonganPerKarungKg;
        previewKotor += berat;
        previewPotongan += AppConfig.potonganPerKarungKg;
        previewBersih += bersih;
        previewTotal += (bersih * harga).round();
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 10,
                  spacing: 10,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hasLockedSticker
                              ? 'Timbang Stiker Barcode Karung'
                              : 'Tabel Sortir & Timbang Karung',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _hasLockedSticker
                              ? 'Detail barcode tampil otomatis (permanen). Isi berat kotor, subtotal langsung terhitung.'
                              : 'Potongan -2 kg/karung dikunci di server. Berat kotor wajib > 2 kg.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed:
                              _scanningBarcode ? null : _openCameraScanner,
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Scan Stiker'),
                        ),
                        if (!_hasLockedSticker)
                          FilledButton.tonalIcon(
                            onPressed: _addKarungRow,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Tambah Karung'),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...List.generate(_rows.length, (index) {
                  final row = _rows[index];
                  final isLockedFromLabel = row.idLabelKarung != null;
                  final berat =
                      double.tryParse(row.beratCtrl.text.replaceAll(',', '.')) ??
                      0;
                  final harga = row.hargaPerKg;
                  final valid = berat > AppConfig.beratKotorMinimumKg;
                  final bersih = valid
                      ? (berat - AppConfig.potonganPerKarungKg)
                      : 0.0;
                  final subtotal = (bersih * harga).round();
                  final beratText = row.beratCtrl.text.trim();
                  final isBeratEmpty = beratText.isEmpty;

                  final matchedGradeList = _grades.where(
                    (g) => g.kodeTali == row.kodeTali,
                  );
                  final gradeDisplay = (row.namaGrade != null &&
                          row.namaGrade!.isNotEmpty)
                      ? '${row.kodeTali} • ${row.namaGrade}'
                      : (matchedGradeList.isNotEmpty
                            ? '${matchedGradeList.first.kodeTali} • ${matchedGradeList.first.namaGrade}'
                            : row.kodeTali);

                  final beratField = TextField(
                    controller: row.beratCtrl,
                    focusNode: row.beratFocus,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {
                      _userEditedRows = true;
                    }),
                    decoration: InputDecoration(
                      labelText: 'Berat Kotor (kg)',
                      hintText: 'Input berat timbang',
                      helperText: isBeratEmpty && isLockedFromLabel
                          ? 'Scan OK — masukkan berat (> 2 kg)'
                          : null,
                      errorText: (isBeratEmpty || valid) ? null : 'Harus > 2 kg',
                    ),
                  );

                  final bandolDisplay = row.bandolLabel ??
                      (_selectedBandol != null
                          ? '${_selectedBandol!.namaBandol} (${_selectedBandol!.barcodeId})'
                          : '-');
                  final daerahDisplay =
                      row.asalDaerah ?? _selectedBandol?.asalDaerah;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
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
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Karung #${index + 1}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                  if (row.kodeLabel != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryGreen.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.qr_code_2_rounded,
                                            size: 13,
                                            color: AppTheme.primaryGreenDark,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'Stiker: ${row.kodeLabel}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.primaryGreenDark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!isLockedFromLabel)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: () => _openSpkBaDialog(index),
                                icon: const Icon(Icons.auto_awesome, size: 15),
                                label: Text(
                                  row.penilaianMutu == null
                                      ? 'Uji BA/SPK'
                                      : 'Ubah BA/SPK',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: isLockedFromLabel
                                  ? 'Batalkan stiker'
                                  : 'Hapus baris',
                              onPressed: () => _removeKarungRow(index),
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.shade600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (isLockedFromLabel) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.borderSoft),
                            ),
                            child: Column(
                              children: [
                                _stickerInfoRow('Mitra Bandol', bandolDisplay),
                                if (daerahDisplay != null &&
                                    daerahDisplay.isNotEmpty)
                                  _stickerInfoRow(
                                    'Asal Daerah',
                                    daerahDisplay,
                                  ),
                                _stickerInfoRow('Grade / Tali', gradeDisplay),
                                _stickerInfoRow(
                                  'Harga / kg',
                                  '${AppFormatters.rupiah(harga)} / kg',
                                ),
                                if (row.penilaianMutu != null)
                                  _stickerInfoRow(
                                    'Skor Mutu',
                                    '${row.penilaianMutu!.c1Warna}/${row.penilaianMutu!.c2Kekeringan}/${row.penilaianMutu!.c3Aroma}/${row.penilaianMutu!.c4Kerapian}',
                                  ),
                                if (row.catatan != null &&
                                    row.catatan!.isNotEmpty)
                                  _stickerInfoRow('Catatan', row.catatan!),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          beratField,
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.borderSoft),
                            ),
                            child: Column(
                              children: [
                                _stickerInfoRow(
                                  'Potongan Tara',
                                  '-${AppFormatters.kg(AppConfig.potonganPerKarungKg)}',
                                ),
                                _stickerInfoRow(
                                  'Berat Bersih',
                                  AppFormatters.kg(bersih),
                                  highlight: valid,
                                ),
                                _stickerInfoRow(
                                  'Subtotal',
                                  AppFormatters.rupiah(subtotal),
                                  highlight: true,
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final narrow = constraints.maxWidth < 520;
                              final gradeField =
                                  DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue: _grades.any(
                                          (g) => g.kodeTali == row.kodeTali,
                                        )
                                        ? row.kodeTali
                                        : null,
                                    decoration: const InputDecoration(
                                      labelText: 'Kode Tali / Master Grade',
                                    ),
                                    items: _grades
                                        .map(
                                          (g) => DropdownMenuItem(
                                            value: g.kodeTali,
                                            child: Text(
                                              '${g.kodeTali} • ${g.namaGrade}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (kode) {
                                      if (kode == null) return;
                                      final selected = _grades.firstWhere(
                                        (g) => g.kodeTali == kode,
                                      );
                                      setState(() {
                                        row.kodeTali = selected.kodeTali;
                                        row.namaGrade = selected.namaGrade;
                                        row.hargaPerKg = selected.hargaPerKg;
                                      });
                                    },
                                  );

                              if (narrow) {
                                return Column(
                                  children: [
                                    gradeField,
                                    const SizedBox(height: 10),
                                    beratField,
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  Expanded(flex: 3, child: gradeField),
                                  const SizedBox(width: 10),
                                  Expanded(flex: 2, child: beratField),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Harga: ${AppFormatters.rupiah(harga)}/kg',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                              Text(
                                'Potongan: -${AppFormatters.kg(AppConfig.potonganPerKarungKg)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              Text(
                                'Bersih: ${AppFormatters.kg(bersih)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Subtotal: ${AppFormatters.rupiah(subtotal)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                              if (row.penilaianMutu?.ringkasanHasil != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.accentAmber.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    row.penilaianMutu!.ringkasanHasil!,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.primaryGreenDark,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ],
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
                Text(
                  'Ringkasan Transaksi (${_rows.length} karung)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kotor: ${AppFormatters.kg(previewKotor)} • Potongan: -${AppFormatters.kg(previewPotongan)} • Bersih: ${AppFormatters.kg(previewBersih)}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Estimasi Total: ${AppFormatters.rupiah(previewTotal)}',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const LiveClockBadge(
                  onDarkHero: false,
                  prefixLabel: 'Waktu Catat:',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!_hasLockedSticker)
                      OutlinedButton(
                        onPressed:
                            _submittingTx ? null : () => setState(() => _step = 0),
                        child: const Text('Ganti Bandol'),
                      ),
                    FilledButton.icon(
                      onPressed: _submittingTx ? null : _submitTransaksi,
                      icon: _submittingTx
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: const Text('Simpan & Cetak Nota'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stickerInfoRow(String title, String value, {bool highlight = false}) {
    return DetailInfoRow(
      label: title,
      value: value,
      highlight: highlight,
      labelWidth: 102,
    );
  }
}

class _KarungRowControllers {
  int? idLabelKarung;
  String? kodeLabel;
  String kodeTali;
  String? namaGrade;
  String? bandolLabel;
  String? asalDaerah;
  String? catatan;
  int hargaPerKg;
  final TextEditingController beratCtrl;
  final FocusNode beratFocus = FocusNode();
  PenilaianMutuInput? penilaianMutu;

  _KarungRowControllers({
    this.idLabelKarung,
    this.kodeLabel,
    required this.kodeTali,
    this.namaGrade,
    this.bandolLabel,
    this.asalDaerah,
    this.catatan,
    required this.hargaPerKg,
    double? beratKotorKg,
    this.penilaianMutu,
  }) : beratCtrl = TextEditingController(
         text: beratKotorKg != null ? beratKotorKg.toString() : '',
       );

  factory _KarungRowControllers.fromLabel(LabelKarungItem label) {
    return _KarungRowControllers(
      idLabelKarung: label.id,
      kodeLabel: label.kodeLabel,
      kodeTali: label.kodeTali,
      namaGrade: label.namaGrade,
      bandolLabel: '${label.bandol.namaBandol} (${label.bandol.barcodeId})',
      asalDaerah: label.bandol.asalDaerah,
      catatan: label.catatan,
      hargaPerKg: label.hargaPerKg,
      beratKotorKg: label.beratKotorKg,
      penilaianMutu: label.penilaianMutu,
    );
  }

  void dispose() {
    beratCtrl.dispose();
    beratFocus.dispose();
  }
}
