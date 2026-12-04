import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../models/profil_saas_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import 'app_toast.dart';
import 'user_avatar_widget.dart';

class ProfileDetailPopup {
  static Future<void> show(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return Future.value();

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Detail Profil',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return _ProfileDetailCard(user: user, auth: auth);
      },
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.05),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _ProfileDetailCard extends StatefulWidget {
  final UserModel user;
  final AuthProvider auth;

  const _ProfileDetailCard({required this.user, required this.auth});

  @override
  State<_ProfileDetailCard> createState() => _ProfileDetailCardState();
}

class _ProfileDetailCardState extends State<_ProfileDetailCard> {
  ProfilSaasData? _saasData;
  String? _fotoProfil;
  bool _savingPhoto = false;

  @override
  void initState() {
    super.initState();
    _fotoProfil = widget.user.fotoProfil;
    if (widget.user.isPemilik) {
      _loadSaasSummary();
    }
  }

  Future<void> _loadSaasSummary() async {
    try {
      final res = await widget.auth.monitoringService.fetchProfilSaas();
      if (mounted) {
        setState(() => _saasData = res);
      }
    } catch (_) {}
  }

  Future<void> _changePhoto({bool remove = false}) async {
    String? nextData;
    if (!remove) {
      nextData = await ProfilePhotoPicker.pickImageAsDataUri(context);
      if (nextData == null || !mounted) return;
    }

    setState(() => _savingPhoto = true);
    try {
      final updated = await widget.auth.updateOwnProfilePhoto(nextData);
      if (!mounted) return;
      setState(() {
        _fotoProfil = updated.fotoProfil;
        _savingPhoto = false;
      });
      AppToast.show(
        context,
        title: remove ? 'Foto Dihapus' : 'Foto Diperbarui',
        message: remove
            ? 'Foto profil dikembalikan ke bawaan.'
            : 'Foto profil berhasil disimpan.',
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

  String _roleLabel(String role) {
    return switch (role) {
      'admin' => 'ADMIN SISTEM',
      'pemilik' => 'PEMILIK GUDANG',
      _ => 'PETUGAS GUDANG',
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final saas = _saasData?.layananSaas;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      gradient: AppTheme.heroGradient,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            UserAvatarWidget(
                              fotoProfil: _fotoProfil,
                              radius: 28,
                              onDarkBackground: true,
                              showRing: true,
                            ),
                            if (user.isAdmin)
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: InkWell(
                                  onTap: _savingPhoto
                                      ? null
                                      : () => _changePhoto(),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: const BoxDecoration(
                                      color: AppTheme.accentAmber,
                                      shape: BoxShape.circle,
                                    ),
                                    child: _savingPhoto
                                        ? const SizedBox(
                                            width: 12,
                                            height: 12,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 1.8,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                  ),
                                ),
                              ),
                          ],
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
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@${user.username}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _rowInfo('Peran Akun', _roleLabel(user.role)),
                        const Divider(height: 18),
                        _rowInfo('Shift / Tugas', user.shift ?? '-'),
                        const Divider(height: 18),
                        _rowInfo(
                          'Status Akses',
                          user.isActive ? 'AKTIF' : 'NONAKTIF',
                          valueColor: user.isActive
                              ? AppTheme.gradeAColor
                              : Colors.red.shade700,
                        ),
                        if (saas != null) ...[
                          const Divider(height: 18),
                          _rowInfo('Gudang', saas.namaGudang),
                          const Divider(height: 18),
                          _rowInfo('Paket SaaS', saas.labelStatus),
                        ],
                        const Divider(height: 18),
                        _rowInfo('Server API', widget.auth.baseUrl),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            if (user.isAdmin) ...[
                              OutlinedButton.icon(
                                onPressed:
                                    _savingPhoto ? null : () => _changePhoto(),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 16,
                                ),
                                label: const Text('Ubah Foto'),
                              ),
                              if (_fotoProfil != null && _fotoProfil!.isNotEmpty)
                                TextButton(
                                  onPressed: _savingPhoto
                                      ? null
                                      : () => _changePhoto(remove: true),
                                  child: Text(
                                    'Hapus Foto',
                                    style: TextStyle(
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ),
                            ],
                            FilledButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Tutup'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rowInfo(String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
        ),
        const SizedBox(width: 10),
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
