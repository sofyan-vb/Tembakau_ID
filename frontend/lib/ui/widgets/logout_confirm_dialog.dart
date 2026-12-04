import 'package:flutter/material.dart';

import '../../app.dart';
import '../../providers/auth_provider.dart';
import 'app_toast.dart';

class LogoutConfirmHelper {
  static Future<bool> confirmAndLogout(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final user = auth.currentUser;
    final confirmed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Konfirmasi Keluar',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.logout_rounded,
                          color: Colors.red.shade700,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Konfirmasi Keluar',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user != null
                            ? 'Apakah Anda yakin ingin keluar dari akun ${user.nama} (@${user.username})?'
                            : 'Apakah Anda yakin ingin keluar dari sesi saat ini?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red.shade700,
                              ),
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text('Ya, Keluar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );

    if (confirmed != true || !context.mounted) return false;

    await auth.logout();
    final rootCtx = TembakauIdApp.rootNavigatorKey.currentContext;
    if (rootCtx != null && rootCtx.mounted) {
      await AppToast.show(
        rootCtx,
        title: 'Logout Berhasil',
        message: 'Sesi Anda telah diakhiri.',
        type: ToastType.info,
        iconKind: MessageIconKind.logout,
      );
    } else if (context.mounted) {
      await AppToast.show(
        context,
        title: 'Logout Berhasil',
        message: 'Sesi Anda telah diakhiri.',
        type: ToastType.info,
        iconKind: MessageIconKind.logout,
      );
    }
    return true;
  }
}
