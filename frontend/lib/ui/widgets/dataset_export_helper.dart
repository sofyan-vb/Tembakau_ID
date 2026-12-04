import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/utils/formatters.dart';
import '../../models/dataset_model.dart';
import '../../providers/auth_provider.dart';
import 'app_toast.dart';

class DatasetExportHelper {
  static Future<void> exportCsv(BuildContext context) async {
    final intel = context.read<AuthProvider>().intelligenceService;

    try {
      final csv = await intel.exportCsvString();
      if (!context.mounted) return;

      if (kIsWeb) {
        await Clipboard.setData(ClipboardData(text: csv));
        if (!context.mounted) return;
        AppToast.show(
          context,
          title: 'Ekspor CSV Berhasil',
          message: 'Dataset CSV disalin ke clipboard (mode Web).',
          type: ToastType.success,
          iconKind: MessageIconKind.download,
        );
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}${Platform.pathSeparator}tembakauid_dataset_$ts.csv');
      await file.writeAsString(csv, flush: true);

      if (!context.mounted) return;
      await AppToast.show(
        context,
        title: 'Ekspor CSV Berhasil',
        message: 'File dataset disimpan ke folder Dokumen.',
        type: ToastType.success,
        iconKind: MessageIconKind.download,
      );
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ekspor CSV Berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('File dataset CSV ber-BOM UTF-8 berhasil disimpan ke:'),
              const SizedBox(height: 8),
              SelectableText(
                file.path,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: csv));
                Navigator.of(ctx).pop();
                AppToast.show(
                  context,
                  title: 'CSV Disalin',
                  message: 'Isi CSV disalin ke clipboard.',
                  type: ToastType.success,
                  iconKind: MessageIconKind.download,
                );
              },
              child: const Text('Salin Isi CSV'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      AppToast.show(
        context,
        title: 'Ekspor CSV Gagal',
        message: e.message,
        type: ToastType.error,
      );
    } catch (e) {
      if (!context.mounted) return;
      AppToast.show(
        context,
        title: 'Ekspor CSV Gagal',
        message: e.toString(),
        type: ToastType.error,
      );
    }
  }

  static Future<void> previewJsonDataset(BuildContext context) async {
    final intel = context.read<AuthProvider>().intelligenceService;

    try {
      final result = await intel.exportJson();
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => _DatasetJsonPreviewDialog(data: result),
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      AppToast.show(
        context,
        title: 'Gagal Memuat Dataset',
        message: e.message,
        type: ToastType.error,
      );
    } catch (e) {
      if (!context.mounted) return;
      AppToast.show(
        context,
        title: 'Gagal Memuat Dataset',
        message: e.toString(),
        type: ToastType.error,
      );
    }
  }
}

class _DatasetJsonPreviewDialog extends StatelessWidget {
  final DatasetExportResponse data;

  const _DatasetJsonPreviewDialog({required this.data});

  @override
  Widget build(BuildContext context) {
    final previewRows = data.data.take(15).toList();
    return AlertDialog(
      title: Text('Pratinjau Dataset (${data.totalRecords} baris)'),
      content: SizedBox(
        width: 720,
        height: 400,
        child: previewRows.isEmpty
            ? const Center(child: Text('Belum ada catatan dataset.'))
            : ListView.separated(
                itemCount: previewRows.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final row = previewRows[index];
                  return ListTile(
                    dense: true,
                    title: Text(
                      '${row.noNota} • ${row.namaBandol} (${row.kodeTali} / ${row.namaGrade})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Kotor ${AppFormatters.kg(row.beratKotorKg)} | Bersih ${AppFormatters.kg(row.beratBersihKg)} | ${AppFormatters.rupiah(row.subtotal)}'
                      '${row.hasilBaMutu != null ? ' | BA: ${row.hasilBaMutu}' : ''}'
                      '${row.skorFuzzyAhp != null ? ' | SPK: ${row.skorFuzzyAhp}' : ''}',
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
