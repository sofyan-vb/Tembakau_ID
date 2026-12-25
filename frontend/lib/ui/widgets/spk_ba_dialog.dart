import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/spk_model.dart';
import '../../models/transaksi_model.dart';
import '../../providers/auth_provider.dart';

class SpkBaEvaluationSelection {
  final String recommendedGrade;
  final int recommendedPricePerKg;
  final PenilaianMutuInput penilaianMutu;

  const SpkBaEvaluationSelection({
    required this.recommendedGrade,
    required this.recommendedPricePerKg,
    required this.penilaianMutu,
  });
}

class SpkBaDialog extends StatefulWidget {
  final PenilaianMutuInput? initialMutu;

  const SpkBaDialog({super.key, this.initialMutu});

  @override
  State<SpkBaDialog> createState() => _SpkBaDialogState();
}

class _SpkBaDialogState extends State<SpkBaDialog> {
  late int _c1Warna;
  late int _c2Kekeringan;
  late int _c3Aroma;
  late int _c4Kerapian;

  String _warnaTeks = 'kuning keemasan';
  String _kekeringanTeks = 'kering merata';
  String _ketebalanTeks = 'sedang';
  String _aromaTeks = 'harum tajam';
  bool _useDescriptiveForBa = false;

  bool _loading = false;
  String? _error;
  BaPrediksiResult? _baResult;
  FuzzyAhpResult? _spkResult;

  @override
  void initState() {
    super.initState();
    _c1Warna = widget.initialMutu?.c1Warna ?? 4;
    _c2Kekeringan = widget.initialMutu?.c2Kekeringan ?? 4;
    _c3Aroma = widget.initialMutu?.c3Aroma ?? 4;
    _c4Kerapian = widget.initialMutu?.c4Kerapian ?? 4;
  }

  Future<void> _runEvaluation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final intel = context.read<AuthProvider>().intelligenceService;
    try {
      final results = await Future.wait([
        _useDescriptiveForBa
            ? intel.prediksiMutu(
                warna: _warnaTeks,
                kekeringan: _kekeringanTeks,
                ketebalan: _ketebalanTeks,
                aroma: _aromaTeks,
              )
            : intel.prediksiMutu(
                c1Warna: _c1Warna,
                c2Kekeringan: _c2Kekeringan,
                c3Aroma: _c3Aroma,
                c4Kerapian: _c4Kerapian,
              ),
        intel.hitungGrade(
          c1Warna: _c1Warna,
          c2Kekeringan: _c2Kekeringan,
          c3Aroma: _c3Aroma,
          c4Kerapian: _c4Kerapian,
        ),
      ]);

      if (!mounted) return;
      setState(() {
        _baResult = results[0] as BaPrediksiResult;
        _spkResult = results[1] as FuzzyAhpResult;
        _loading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _applyAndClose() {
    final spk = _spkResult;
    if (spk == null) return;

    final summary =
        '${_baResult?.kelasMutu ?? ''} • ${spk.rekomendasiGrade} (${spk.skorFuzzyAhp.toStringAsFixed(2)})';

    Navigator.of(context).pop(
      SpkBaEvaluationSelection(
        recommendedGrade: spk.rekomendasiGrade,
        recommendedPricePerKg: spk.rentangHargaPerKg.acuan,
        penilaianMutu: PenilaianMutuInput(
          c1Warna: _c1Warna,
          c2Kekeringan: _c2Kekeringan,
          c3Aroma: _c3Aroma,
          c4Kerapian: _c4Kerapian,
          ringkasanHasil: summary,
        ),
      ),
    );
  }

  Widget _buildScoreRow(
    String label,
    String bobot,
    int value,
    ValueChanged<int> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                '$label ($bobot)',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Skor: $value / 5',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: 1,
          max: 5,
          divisions: 4,
          label: '$value',
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      actionsOverflowAlignment: OverflowBarAlignment.end,
      actionsOverflowButtonSpacing: 8,
      title: const Row(
        children: [
          Icon(Icons.auto_awesome, color: AppTheme.primaryGreen),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Uji Mutu BA (Decision Tree) & SPK Fuzzy-AHP',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Masukkan penilaian fisik karung (skala 1–5) untuk mendapatkan rekomendasi mutu, grade, dan rentang harga beli.',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              _buildScoreRow(
                'C1 - Warna Daun',
                '35%',
                _c1Warna,
                (v) => setState(() => _c1Warna = v),
              ),
              _buildScoreRow(
                'C2 - Kekeringan',
                '30%',
                _c2Kekeringan,
                (v) => setState(() => _c2Kekeringan = v),
              ),
              _buildScoreRow(
                'C3 - Aroma',
                '20%',
                _c3Aroma,
                (v) => setState(() => _c3Aroma = v),
              ),
              _buildScoreRow(
                'C4 - Kerapian / Ketebalan',
                '15%',
                _c4Kerapian,
                (v) => setState(() => _c4Kerapian = v),
              ),
              const Divider(height: 20),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Pilih ciri fisik daun (BA Decision Tree)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                value: _useDescriptiveForBa,
                onChanged: (v) => setState(() => _useDescriptiveForBa = v),
              ),
              if (_useDescriptiveForBa) ...[
                const SizedBox(height: 8),
                Column(
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _warnaTeks,
                      decoration: const InputDecoration(labelText: 'Warna'),
                      items: const [
                        DropdownMenuItem(
                          value: 'kuning keemasan',
                          child: Text(
                            'Kuning Keemasan (Tinggi)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'kuning kecoklatan',
                          child: Text(
                            'Kuning Kecoklatan (Sedang)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'gelap kusam',
                          child: Text(
                            'Gelap / Kusam (Rendah)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _warnaTeks = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _kekeringanTeks,
                      decoration: const InputDecoration(
                        labelText: 'Kekeringan',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'kering merata',
                          child: Text(
                            'Kering Merata (Tinggi)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'sedang',
                          child: Text(
                            'Sedang / Cukup',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'lembap',
                          child: Text(
                            'Lembap (Rendah)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _kekeringanTeks = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _aromaTeks,
                      decoration: const InputDecoration(labelText: 'Aroma'),
                      items: const [
                        DropdownMenuItem(
                          value: 'harum tajam',
                          child: Text(
                            'Harum Tajam (Tinggi)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'standar',
                          child: Text(
                            'Standar (Sedang)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'lemah',
                          child: Text(
                            'Lemah (Rendah)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _aromaTeks = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _ketebalanTeks,
                      decoration: const InputDecoration(
                        labelText: 'Ketebalan',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'tebal',
                          child: Text(
                            'Tebal / Optimal (Tinggi)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'sedang',
                          child: Text(
                            'Sedang',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'tipis',
                          child: Text(
                            'Tipis (Rendah)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _ketebalanTeks = v);
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _loading ? null : _runEvaluation,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_loading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(Icons.analytics_outlined, size: 18),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'Hitung Prediksi Mutu & Skor Fuzzy-AHP',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                ),
              ],
              if (_baResult != null && _spkResult != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'SPK Fuzzy-AHP: ${_spkResult!.rekomendasiGrade}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              'Skor ${_spkResult!.skorFuzzyAhp.toStringAsFixed(4)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Rentang Harga: ${AppFormatters.rupiah(_spkResult!.rentangHargaPerKg.min)} – ${AppFormatters.rupiah(_spkResult!.rentangHargaPerKg.max)}/kg (Acuan: ${AppFormatters.rupiah(_spkResult!.rentangHargaPerKg.acuan)}/kg)',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const Divider(height: 16),
                      Text(
                        'BA Decision Tree: ${_baResult!.kelasMutu} (${_baResult!.rekomendasiGrade}, Keyakinan ${(_baResult!.confidence * 100).toStringAsFixed(0)}%)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ..._baResult!.jalurKeputusan.map(
                        (step) => Text(
                          '• $step',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
        FilledButton.icon(
          onPressed: _spkResult == null ? null : _applyAndClose,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Terapkan ke Karung'),
        ),
      ],
    );
  }
}
