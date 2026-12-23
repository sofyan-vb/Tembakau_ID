import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaksi_model.dart';
import '../../providers/auth_provider.dart';

class NotaPreviewDialog extends StatefulWidget {
  final int idTransaksi;

  const NotaPreviewDialog({super.key, required this.idTransaksi});

  @override
  State<NotaPreviewDialog> createState() => _NotaPreviewDialogState();
}

class _NotaPreviewDialogState extends State<NotaPreviewDialog> {
  NotaTransaksi? _nota;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNota();
  }

  Future<void> _loadNota() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final nota = await context
          .read<AuthProvider>()
          .posTimbangService
          .fetchNota(widget.idTransaksi);
      if (!mounted) return;
      setState(() {
        _nota = nota;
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

  Future<Uint8List> _buildPdfBytes(
    PdfPageFormat format,
    NotaTransaksi nota,
  ) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(14),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  nota.namaGudang,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'NOTA TIMBANG TEMBAKAU',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Divider(),
              pw.Text(
                'No Nota : ${nota.noNota}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Tanggal : ${nota.tanggalCetak}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Petugas : ${nota.petugas.nama} (${nota.petugas.shift ?? "-"})',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Bandol  : ${nota.bandol.namaBandol} [${nota.bandol.barcodeId}]',
                style: const pw.TextStyle(fontSize: 9),
              ),
              if (nota.bandol.asalDaerah != null)
                pw.Text(
                  'Daerah  : ${nota.bandol.asalDaerah}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              pw.Divider(),
              ...nota.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '${item.no}. ${item.kodeTali} (${item.namaGrade})',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '   ${item.beratKotorKg} - ${item.potonganKg} = ${item.beratBersihKg} kg x ${AppFormatters.rupiah(item.hargaPerKg)}',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                          pw.Text(
                            AppFormatters.rupiah(item.subtotal),
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              pw.Divider(),
              _pdfRow('Jumlah Karung', '${nota.ringkasan.jumlahKarung} karung'),
              _pdfRow(
                'Total Berat Kotor',
                AppFormatters.kg(nota.ringkasan.totalKotorKg),
              ),
              _pdfRow(
                'Total Potongan (-2kg)',
                AppFormatters.kg(nota.ringkasan.totalPotonganKg),
              ),
              _pdfRow(
                'Total Berat Bersih',
                AppFormatters.kg(nota.ringkasan.totalBersihKg),
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL BAYAR',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    AppFormatters.rupiah(nota.ringkasan.totalHarga),
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'Terima kasih - TembakauID',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfRow(String label, String value) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
        pw.Text(value, style: const pw.TextStyle(fontSize: 8)),
      ],
    );
  }

  Future<void> _printNota({required bool thermal80mm}) async {
    final nota = _nota;
    if (nota == null) return;
    final pageFormat = thermal80mm ? PdfPageFormat.roll80 : PdfPageFormat.a4;
    await Printing.layoutPdf(
      name: '${nota.noNota}.pdf',
      onLayout: (format) => _buildPdfBytes(pageFormat, nota),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: const Row(
        children: [
          Icon(Icons.receipt_long, color: AppTheme.primaryGreen),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Nota Transaksi Timbang',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: _loading
            ? const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            : _error != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadNota,
                    child: const Text('Muat Ulang'),
                  ),
                ],
              )
            : _buildReceiptContent(_nota!),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
        if (_nota != null) ...[
          OutlinedButton.icon(
            onPressed: () => _printNota(thermal80mm: true),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Struk 80mm'),
          ),
          FilledButton.icon(
            onPressed: () => _printNota(thermal80mm: false),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Cetak / PDF A4'),
          ),
        ],
      ],
    );
  }

  Widget _buildReceiptContent(NotaTransaksi nota) {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFBF8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Text(
                    nota.namaGudang,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    nota.noNota,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  Text(
                    nota.tanggalCetak,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const Divider(height: 20),
            _infoLine('Mitra Bandol', '${nota.bandol.namaBandol} (${nota.bandol.barcodeId})'),
            if (nota.bandol.asalDaerah != null)
              _infoLine('Asal Daerah', nota.bandol.asalDaerah!),
            _infoLine(
              'Petugas',
              '${nota.petugas.nama} (${nota.petugas.shift ?? "-"})',
            ),
            const Divider(height: 20),
            ...nota.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.no}. ${item.kodeTali} • ${item.namaGrade}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Kotor ${AppFormatters.kg(item.beratKotorKg)} - Potongan ${AppFormatters.kg(item.potonganKg)} = Bersih ${AppFormatters.kg(item.beratBersihKg)} × ${AppFormatters.rupiah(item.hargaPerKg)}',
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
                      AppFormatters.rupiah(item.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 20),
            _infoLine('Jumlah Karung', '${nota.ringkasan.jumlahKarung} karung'),
            _infoLine(
              'Total Berat Kotor',
              AppFormatters.kg(nota.ringkasan.totalKotorKg),
            ),
            _infoLine(
              'Total Potongan (-2 kg/karung)',
              '-${AppFormatters.kg(nota.ringkasan.totalPotonganKg)}',
            ),
            _infoLine(
              'Total Berat Bersih',
              AppFormatters.kg(nota.ringkasan.totalBersihKg),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'TOTAL PEMBAYARAN',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppFormatters.rupiah(nota.ringkasan.totalHarga),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
