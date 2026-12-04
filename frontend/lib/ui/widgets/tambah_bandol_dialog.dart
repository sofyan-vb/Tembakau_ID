import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../models/mitra_bandol_model.dart';
import '../../providers/auth_provider.dart';

class TambahBandolDialog extends StatefulWidget {
  const TambahBandolDialog({super.key});

  @override
  State<TambahBandolDialog> createState() => _TambahBandolDialogState();
}

class _TambahBandolDialogState extends State<TambahBandolDialog> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _asalCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hpCtrl.dispose();
    _asalCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final created = await context
          .read<AuthProvider>()
          .posTimbangService
          .createBandol(
            namaBandol: _namaCtrl.text,
            noHp: _hpCtrl.text,
            asalDaerah: _asalCtrl.text,
            barcodeId: _barcodeCtrl.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop<MitraBandol>(created);
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isSaving = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Mitra Bandol Baru'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(color: Colors.red.shade800, fontSize: 13),
                    ),
                  ),
                ],
                TextFormField(
                  controller: _namaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Mitra Bandol *',
                    hintText: 'Contoh: Pak Joko',
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Nama bandol wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP / WhatsApp',
                    hintText: '0812xxxxxxxx',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _asalCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Asal Daerah',
                    hintText: 'Pamekasan / Sumenep / Sampang',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _barcodeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kode Barcode (Opsional)',
                    hintText: 'Kosongkan untuk otomatis (BND-XXXX)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.person_add),
          label: const Text('Simpan Mitra'),
        ),
      ],
    );
  }
}
