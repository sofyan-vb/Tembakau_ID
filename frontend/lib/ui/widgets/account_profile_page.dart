import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import 'app_toast.dart';
import 'logout_confirm_dialog.dart';
import 'user_avatar_widget.dart';

class AccountProfilePage extends StatefulWidget {
  const AccountProfilePage({super.key});

  @override
  State<AccountProfilePage> createState() => _AccountProfilePageState();
}

class _AccountProfilePageState extends State<AccountProfilePage> {
  bool _savingPhoto = false;

  String _roleTitle(String role) {
    return switch (role) {
      'admin' => 'ADMIN SISTEM',
      'pemilik' => 'PEMILIK GUDANG',
      _ => 'PETUGAS GUDANG',
    };
  }

  Color _roleColor(String role) {
    return switch (role) {
      'admin' => Colors.indigo,
      'pemilik' => AppTheme.accentAmber,
      _ => AppTheme.primaryGreen,
    };
  }

  Future<void> _updatePhoto({bool remove = false}) async {
    String? nextData;
    if (!remove) {
      nextData = await ProfilePhotoPicker.pickImageAsDataUri(context);
      if (nextData == null || !mounted) return;
    }

    setState(() => _savingPhoto = true);
    try {
      await context.read<AuthProvider>().updateOwnProfilePhoto(nextData);
      if (!mounted) return;
      setState(() => _savingPhoto = false);
      AppToast.show(
        context,
        title: remove ? 'Foto Dihapus' : 'Foto Profil Diperbarui',
        message: remove
            ? 'Foto profil dikembalikan ke bawaan.'
            : 'Foto profil baru berhasil disimpan.',
        type: ToastType.success,
        iconKind: remove ? MessageIconKind.delete : MessageIconKind.photo,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _savingPhoto = false);
      AppToast.show(
        context,
        title: 'Gagal Mengubah Foto',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser!;
    final roleColor = _roleColor(user.role);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    UserAvatarWidget(
                      fotoProfil: user.fotoProfil,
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
                            user.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${user.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: roleColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  _roleTitle(user.role),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: roleColor,
                                  ),
                                ),
                              ),
                              if (user.shift != null && user.shift!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceCream,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppTheme.borderSoft,
                                    ),
                                  ),
                                  child: Text(
                                    user.shift!,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (user.isAdmin) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _savingPhoto ? null : () => _updatePhoto(),
                        icon: _savingPhoto
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text('Ubah Foto Profil'),
                      ),
                      if (user.fotoProfil != null &&
                          user.fotoProfil!.isNotEmpty)
                        TextButton.icon(
                          onPressed: _savingPhoto
                              ? null
                              : () => _updatePhoto(remove: true),
                          icon: Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Colors.red.shade700,
                          ),
                          label: Text(
                            'Hapus Foto',
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                        ),
                    ],
                  ),
                ],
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
                  'Informasi Akun & Koneksi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _detailRow(
                  'Status Akses',
                  user.isActive ? 'AKTIF' : 'NONAKTIF',
                  valueColor:
                      user.isActive ? AppTheme.gradeAColor : Colors.red.shade700,
                ),
                const Divider(height: 20),
                _detailRow('Server API', auth.baseUrl),
                if (user.isPetugas) ...[
                  const Divider(height: 20),
                  _detailRow(
                    'Nota Sesi Perangkat',
                    '${auth.recentNotas.length} nota tersimpan',
                  ),
                ],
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
            onPressed: () => LogoutConfirmHelper.confirmAndLogout(context, auth),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar (Logout)'),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? Colors.grey.shade900,
            ),
          ),
        ),
      ],
    );
  }
}
