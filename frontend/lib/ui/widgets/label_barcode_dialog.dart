import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/label_karung_model.dart';
import 'detail_info_row.dart';

class LabelBarcodeDialog extends StatelessWidget {
  final LabelKarungItem label;

  const LabelBarcodeDialog({super.key, required this.label});

  Future<Uint8List> _buildStickerPdf(PdfPageFormat format) async {
    final doc = pw.Document();
    final isRoll = format == PdfPageFormat.roll80;

    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.all(isRoll ? 10 : 28),
        build: (_) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey700, width: 1.4),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  label.namaGudang,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: isRoll ? 11 : 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'STIKER BARCODE KARUNG TEMBAKAU',
                  style: pw.TextStyle(fontSize: isRoll ? 8 : 10),
                ),
                pw.Divider(),
                pw.SizedBox(height: 6),
                pw.BarcodeWidget(
                  data: label.kodeLabel,
                  barcode: pw.Barcode.qrCode(),
                  width: isRoll ? 96 : 124,
                  height: isRoll ? 96 : 124,
                ),
                pw.SizedBox(height: 10),
                pw.BarcodeWidget(
                  data: label.kodeLabel,
                  barcode: pw.Barcode.code128(),
                  width: isRoll ? 172 : 230,
                  height: isRoll ? 38 : 46,
                  drawText: true,
                  textStyle: pw.TextStyle(
                    fontSize: isRoll ? 8 : 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Divider(),
                _pdfInfoRow('Mitra Bandol', '${label.bandol.namaBandol} (${label.bandol.barcodeId})', isRoll: isRoll),
                if (label.bandol.asalDaerah != null &&
                    label.bandol.asalDaerah!.isNotEmpty)
                  _pdfInfoRow('Asal Daerah', label.bandol.asalDaerah!, isRoll: isRoll),
                _pdfInfoRow('Grade / Tali', '${label.kodeTali} • ${label.namaGrade}', isRoll: isRoll),
                _pdfInfoRow('Harga Acuan', '${AppFormatters.rupiah(label.hargaPerKg)} / kg', isRoll: isRoll),
                if (label.hasBerat) ...[
                  _pdfInfoRow('Berat Kotor', AppFormatters.kg(label.beratKotorKg!), isRoll: isRoll),
                  _pdfInfoRow('Potongan Tara', '-${AppFormatters.kg(label.potonganKg)}', isRoll: isRoll),
                  _pdfInfoRow('Berat Bersih', AppFormatters.kg(label.beratBersihKg ?? 0), isRoll: isRoll),
                  _pdfInfoRow('Total Nilai', AppFormatters.rupiah(label.subtotal ?? 0), isRoll: isRoll),
                ] else ...[
                  _pdfInfoRow('Potongan Tara', '-${AppFormatters.kg(label.potonganKg)} (saat timbang)', isRoll: isRoll),
                  _pdfInfoRow('Berat Timbang', '_________ kg (isi di Pos Timbang)', isRoll: isRoll),
                ],
                if (label.catatan != null && label.catatan!.isNotEmpty)
                  _pdfInfoRow('Catatan', label.catatan!, isRoll: isRoll),
              ],
            ),
          );
        },
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfInfoRow(String title, String value, {bool isRoll = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: isRoll ? 66 : 86,
            child: pw.Text(title, style: const pw.TextStyle(fontSize: 8.5)),
          ),
          pw.Text(' : ', style: const pw.TextStyle(fontSize: 8.5)),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printSticker({required bool thermal80mm}) async {
    final format = thermal80mm ? PdfPageFormat.roll80 : PdfPageFormat.a4;
    await Printing.layoutPdf(
      name: '${label.kodeLabel}.pdf',
      onLayout: (_) => _buildStickerPdf(format),
    );
  }

  Future<void> _shareSticker() async {
    final bytes = await _buildStickerPdf(PdfPageFormat.a4);
    await Printing.sharePdf(bytes: bytes, filename: '${label.kodeLabel}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      actionsOverflowAlignment: OverflowBarAlignment.end,
      actionsOverflowButtonSpacing: 8,
      title: const Row(
        children: [
          Icon(Icons.qr_code_2_rounded, color: AppTheme.primaryGreen),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Stiker Barcode Karung',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderSoft),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.namaGudang,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (label.isTersedia
                            ? AppTheme.gradeAColor
                            : AppTheme.accentAmber)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    label.isTersedia
                        ? 'SIAP TEMPEL & TIMBANG'
                        : 'SUDAH DITIMBANG (${label.noNota ?? "-"})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: label.isTersedia
                          ? AppTheme.gradeAColor
                          : Colors.orange.shade900,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: CustomPaint(
                      size: const Size(148, 148),
                      painter: _BarcodeCanvasPainter(
                        barcode: pw.Barcode.qrCode(),
                        data: label.kodeLabel,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CustomPaint(
                    size: const Size(220, 44),
                    painter: _BarcodeCanvasPainter(
                      barcode: pw.Barcode.code128(),
                      data: label.kodeLabel,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  label.kodeLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: AppTheme.primaryGreenDark,
                  ),
                ),
                const Divider(height: 22),
                DetailInfoRow(
                  label: 'Mitra Bandol',
                  value: '${label.bandol.namaBandol} (${label.bandol.barcodeId})',
                  labelWidth: 108,
                ),
                if (label.bandol.asalDaerah != null &&
                    label.bandol.asalDaerah!.isNotEmpty)
                  DetailInfoRow(
                    label: 'Asal Daerah',
                    value: label.bandol.asalDaerah!,
                    labelWidth: 108,
                  ),
                DetailInfoRow(
                  label: 'Grade / Tali',
                  value: '${label.kodeTali} • ${label.namaGrade}',
                  labelWidth: 108,
                ),
                DetailInfoRow(
                  label: 'Harga / kg',
                  value: '${AppFormatters.rupiah(label.hargaPerKg)} / kg',
                  labelWidth: 108,
                ),
                if (label.hasBerat) ...[
                  DetailInfoRow(
                    label: 'Berat Kotor',
                    value: AppFormatters.kg(label.beratKotorKg!),
                    labelWidth: 108,
                  ),
                  DetailInfoRow(
                    label: 'Potongan Tara',
                    value: '-${AppFormatters.kg(label.potonganKg)}',
                    labelWidth: 108,
                  ),
                  DetailInfoRow(
                    label: 'Berat Bersih',
                    value: AppFormatters.kg(label.beratBersihKg ?? 0),
                    highlight: true,
                    labelWidth: 108,
                  ),
                  DetailInfoRow(
                    label: 'Total Nilai',
                    value: AppFormatters.rupiah(label.subtotal ?? 0),
                    highlight: true,
                    labelWidth: 108,
                  ),
                ] else ...[
                  const DetailInfoRow(
                    label: 'Berat Tembakau',
                    value: 'Diinput di Pos Timbang setelah scan',
                    labelWidth: 108,
                  ),
                  DetailInfoRow(
                    label: 'Potongan Tara',
                    value: '-${AppFormatters.kg(label.potonganKg)} (otomatis)',
                    labelWidth: 108,
                  ),
                ],
                if (label.penilaianMutu != null)
                  DetailInfoRow(
                    label: 'Skor Mutu',
                    value:
                        '${label.penilaianMutu!.c1Warna}/${label.penilaianMutu!.c2Kekeringan}/${label.penilaianMutu!.c3Aroma}/${label.penilaianMutu!.c4Kerapian}',
                    labelWidth: 108,
                  ),
                if (label.catatan != null && label.catatan!.isNotEmpty)
                  DetailInfoRow(
                    label: 'Catatan',
                    value: label.catatan!,
                    labelWidth: 108,
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
        OutlinedButton.icon(
          onPressed: _shareSticker,
          icon: const Icon(Icons.share_outlined, size: 18),
          label: const Text('Bagikan PDF'),
        ),
        OutlinedButton.icon(
          onPressed: () => _printSticker(thermal80mm: true),
          icon: const Icon(Icons.print_outlined, size: 18),
          label: const Text('Stiker 80mm'),
        ),
        FilledButton.icon(
          onPressed: () => _printSticker(thermal80mm: false),
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          label: const Text('Cetak A4'),
        ),
      ],
    );
  }
}

class _BarcodeCanvasPainter extends CustomPainter {
  final pw.Barcode barcode;
  final String data;

  const _BarcodeCanvasPainter({required this.barcode, required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    try {
      final elements = barcode.make(
        data,
        width: size.width,
        height: size.height,
        drawText: false,
      );
      for (final el in elements) {
        if (el is pw.BarcodeBar && el.black) {
          canvas.drawRect(
            Rect.fromLTWH(el.left, el.top, el.width, el.height),
            paint,
          );
        }
      }
    } catch (_) {
      // Abaikan jika data sementara belum valid untuk barcode.
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodeCanvasPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.barcode.name != barcode.name;
  }
}
