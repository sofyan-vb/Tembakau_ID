import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/rekap_model.dart';
import '../../providers/auth_provider.dart';
import 'app_toast.dart';
import 'nota_preview_dialog.dart';

class RekapTransaksiList extends StatelessWidget {
  final List<RekapTransaksiItem> items;
  final Future<void> Function() onDeleted;

  const RekapTransaksiList({
    super.key,
    required this.items,
    required this.onDeleted,
  });

  Future<void> _confirmDelete(
    BuildContext context,
    RekapTransaksiItem tx,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Nota ${tx.noNota} (${tx.namaBandol} • ${AppFormatters.kg(tx.totalBersihKg)}) akan dihapus permanen dan grafik akan diperbarui otomatis.',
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
    if (confirmed != true || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    try {
      await auth.posTimbangService.deleteTransaksi(tx.idTransaksi);
      await auth.removeRecentNota(tx.idTransaksi);
      if (!context.mounted) return;
      await AppToast.show(
        context,
        title: 'Transaksi Dihapus',
        message: 'Nota ${tx.noNota} telah dihapus dan grafik diperbarui.',
        type: ToastType.success,
        iconKind: MessageIconKind.delete,
      );
      await onDeleted();
    } on ApiException catch (e) {
      if (!context.mounted) return;
      await AppToast.show(
        context,
        title: 'Gagal Menghapus',
        message: e.message,
        type: ToastType.error,
      );
    } catch (e) {
      if (!context.mounted) return;
      await AppToast.show(
        context,
        title: 'Gagal Menghapus',
        message: e.toString(),
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rincian Nota Tanggal Ini',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            ...items.map(
              (tx) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_rounded,
                      color: AppTheme.primaryGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${tx.noNota} • ${tx.waktu}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${tx.namaBandol} • ${AppFormatters.kg(tx.totalBersihKg)} • ${AppFormatters.rupiah(tx.totalHarga)}',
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
                    IconButton(
                      tooltip: 'Lihat Nota',
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (_) =>
                              NotaPreviewDialog(idTransaksi: tx.idTransaksi),
                        );
                      },
                      icon: const Icon(
                        Icons.visibility_outlined,
                        color: AppTheme.primaryGreen,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus Transaksi',
                      onPressed: () => _confirmDelete(context, tx),
                      icon: Icon(
                        Icons.delete_outline,
                        color: Colors.red.shade700,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
