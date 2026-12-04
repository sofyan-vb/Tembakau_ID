import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';

enum ToastType { success, error, warning, info }

enum MessageIconKind {
  auto,
  check,
  server,
  logout,
  delete,
  photo,
  download,
  error,
  warning,
  info,
}

class AppToast {
  static BuildContext? _activeDialogContext;

  static Future<void> show(
    BuildContext context, {
    required String message,
    ToastType type = ToastType.info,
    MessageIconKind iconKind = MessageIconKind.auto,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) async {
    final targetContext =
        TembakauIdApp.rootNavigatorKey.currentContext ??
        (context.mounted ? context : null);
    if (targetContext == null || !targetContext.mounted) return;

    if (_activeDialogContext != null && _activeDialogContext!.mounted) {
      Navigator.of(_activeDialogContext!).pop();
      _activeDialogContext = null;
    }

    final (
      Color badgeBg,
      Color accentColor,
      String defaultTitle,
    ) = switch (type) {
      ToastType.success => (
        const Color(0xFFE8F5E9),
        AppTheme.gradeAColor,
        'Berhasil',
      ),
      ToastType.error => (
        Colors.red.shade50,
        Colors.red.shade700,
        'Gagal',
      ),
      ToastType.warning => (
        const Color(0xFFFFF4E5),
        AppTheme.accentAmber,
        'Perhatian',
      ),
      ToastType.info => (
        const Color(0xFFE6F0EC),
        AppTheme.primaryGreen,
        'Informasi',
      ),
    };

    final displayTitle = title ?? defaultTitle;
    final resolvedIconKind = iconKind == MessageIconKind.auto
        ? switch (type) {
            ToastType.success => MessageIconKind.check,
            ToastType.error => MessageIconKind.error,
            ToastType.warning => MessageIconKind.warning,
            ToastType.info => MessageIconKind.info,
          }
        : iconKind;

    await showGeneralDialog<void>(
      context: targetContext,
      barrierDismissible: true,
      barrierLabel: displayTitle,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        _activeDialogContext = ctx;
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
                      AnimatedMessageIcon(
                        type: type,
                        iconKind: resolvedIconKind,
                        color: accentColor,
                        backgroundColor: badgeBg,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        displayTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: accentColor,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('OK'),
                        ),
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
    _activeDialogContext = null;
  }
}

class AnimatedMessageIcon extends StatefulWidget {
  final ToastType type;
  final MessageIconKind iconKind;
  final Color color;
  final Color backgroundColor;
  final double size;

  const AnimatedMessageIcon({
    super.key,
    required this.type,
    this.iconKind = MessageIconKind.auto,
    required this.color,
    required this.backgroundColor,
    this.size = 76,
  });

  MessageIconKind get resolvedKind {
    if (iconKind != MessageIconKind.auto) return iconKind;
    return switch (type) {
      ToastType.success => MessageIconKind.check,
      ToastType.error => MessageIconKind.error,
      ToastType.warning => MessageIconKind.warning,
      ToastType.info => MessageIconKind.info,
    };
  }

  @override
  State<AnimatedMessageIcon> createState() => _AnimatedMessageIconState();
}

class _AnimatedMessageIconState extends State<AnimatedMessageIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 880),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Color> _gradientColors() {
    return switch (widget.type) {
      ToastType.success => const [Color(0xFF15803D), Color(0xFF22C55E)],
      ToastType.error => const [Color(0xFFB91C1C), Color(0xFFEF4444)],
      ToastType.warning => const [Color(0xFFD97706), Color(0xFFF59E0B)],
      ToastType.info => const [AppTheme.primaryGreen, Color(0xFF2D7A63)],
    };
  }

  @override
  Widget build(BuildContext context) {
    final grad = _gradientColors();
    final medalSize = widget.size * 0.72;

    return SizedBox(
      width: widget.size + 14,
      height: widget.size + 14,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;

          // 1. Halo riak lembut mengembang lalu mereda
          final haloT = Curves.easeOutCubic.transform((t / 0.85).clamp(0.0, 1.0));
          final haloScale = 0.65 + haloT * 0.58;
          final haloOpacity = (1.0 - haloT).clamp(0.0, 1.0) * 0.42;

          // 2. Medali inti masuk dengan efek elastis kenyal (bukan linear kaku)
          final medalInT = (t / 0.58).clamp(0.0, 1.0);
          final medalScale = Curves.elasticOut.transform(medalInT);

          // 3. Gerak ekspresif khusus per tipe ikon setelah muncul
          final kind = widget.resolvedKind;
          final reactT = ((t - 0.35) / 0.55).clamp(0.0, 1.0);
          double dx = 0;
          double dy = 0;
          double rotation = 0;
          if (kind == MessageIconKind.error && reactT > 0) {
            dx = math.sin(reactT * math.pi * 3) * (1.0 - reactT) * 5.0;
          } else if (kind == MessageIconKind.warning && reactT > 0) {
            rotation = math.sin(reactT * math.pi * 3) * (1.0 - reactT) * 0.14;
          } else if (kind == MessageIconKind.logout && reactT > 0) {
            dx = math.sin(reactT * math.pi) * 4.0;
          } else if (kind == MessageIconKind.download && reactT > 0) {
            dy = math.sin(reactT * math.pi) * 3.5;
          } else if ((kind == MessageIconKind.check ||
                  kind == MessageIconKind.server) &&
              reactT > 0) {
            rotation = -0.10 * (1.0 - Curves.easeOutBack.transform(reactT));
          }

          return Stack(
            alignment: Alignment.center,
            children: [
              // Riak halo + percikan bintang lembut di sekitar ikon
              CustomPaint(
                size: Size.square(widget.size + 14),
                painter: _HaloSparklePainter(
                  type: widget.type,
                  color: grad.last,
                  progress: t,
                ),
              ),
              if (haloOpacity > 0.01)
                Transform.scale(
                  scale: haloScale,
                  child: Container(
                    width: medalSize,
                    height: medalSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: grad.last.withValues(alpha: haloOpacity),
                    ),
                  ),
                ),
              // Medali gradien dengan bayangan halus dan glif putih beranimasi
              Transform.translate(
                offset: Offset(dx, dy),
                child: Transform.rotate(
                  angle: rotation,
                  child: Transform.scale(
                    scale: medalScale.clamp(0.0, 1.3),
                    child: Container(
                      width: medalSize,
                      height: medalSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: grad,
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: grad.first.withValues(alpha: 0.32),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _buildGlyph(kind, medalSize, t),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGlyph(MessageIconKind kind, double medalSize, double t) {
    final vectorIcon = switch (kind) {
      MessageIconKind.server => Icons.cloud_done_rounded,
      MessageIconKind.logout => Icons.logout_rounded,
      MessageIconKind.delete => Icons.delete_sweep_rounded,
      MessageIconKind.photo => Icons.photo_camera_rounded,
      MessageIconKind.download => Icons.file_download_done_rounded,
      _ => null,
    };

    if (vectorIcon != null) {
      final iconT = ((t - 0.22) / 0.50).clamp(0.0, 1.0);
      final scale = Curves.elasticOut.transform(iconT).clamp(0.0, 1.25);
      return Transform.scale(
        scale: scale,
        child: Icon(
          vectorIcon,
          color: Colors.white,
          size: medalSize * 0.54,
        ),
      );
    }

    return CustomPaint(
      size: Size.square(medalSize * 0.54),
      painter: _MessageGlyphPainter(
        type: widget.type,
        progress: t,
      ),
    );
  }
}

class _HaloSparklePainter extends CustomPainter {
  final ToastType type;
  final Color color;
  final double progress;

  const _HaloSparklePainter({
    required this.type,
    required this.color,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = ((progress - 0.25) / 0.70).clamp(0.0, 1.0);
    if (t <= 0 || t >= 1.0) return;

    final eased = Curves.easeOutCubic.transform(t);
    final alpha = (1.0 - eased) * 0.75;
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.34;
    final travel = size.width * 0.14 * eased;

    final paint = Paint()..color = color.withValues(alpha: alpha);
    const count = 6;
    for (var i = 0; i < count; i++) {
      final angle = (-math.pi / 2) + (2 * math.pi / count) * i + (type == ToastType.success ? 0.2 : 0.0);
      final r = baseR + travel;
      final dotPos = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      final dotSize = (1.0 - eased * 0.55) * (i.isEven ? 3.2 : 2.2);
      canvas.drawCircle(dotPos, dotSize, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HaloSparklePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.type != type;
}

class _MessageGlyphPainter extends CustomPainter {
  final ToastType type;
  final double progress;

  const _MessageGlyphPainter({
    required this.type,
    required this.progress,
  });

  void _drawAnimatedPath(Canvas canvas, Path sourcePath, Paint paint, double t) {
    if (t <= 0) return;
    final metrics = sourcePath.computeMetrics().toList();
    final totalLength = metrics.fold<double>(0, (sum, m) => sum + m.length);
    var remaining = totalLength * t.clamp(0.0, 1.0);
    for (final metric in metrics) {
      if (remaining <= 0) break;
      final drawLen = math.min(remaining, metric.length);
      canvas.drawPath(metric.extractPath(0, drawLen), paint);
      remaining -= drawLen;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final glyphT = Curves.easeOutCubic
        .transform(((progress - 0.20) / 0.56).clamp(0.0, 1.0))
        .clamp(0.0, 1.0);
    if (glyphT <= 0) return;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    switch (type) {
      case ToastType.success:
        final checkPath = Path()
          ..moveTo(w * 0.16, h * 0.53)
          ..lineTo(w * 0.41, h * 0.77)
          ..lineTo(w * 0.85, h * 0.25);
        _drawAnimatedPath(canvas, checkPath, strokePaint, glyphT);
        break;

      case ToastType.error:
        final line1 = (glyphT * 2).clamp(0.0, 1.0);
        final line2 = ((glyphT - 0.45) / 0.55).clamp(0.0, 1.0);
        final p1 = Path()
          ..moveTo(w * 0.23, h * 0.23)
          ..lineTo(w * 0.77, h * 0.77);
        _drawAnimatedPath(canvas, p1, strokePaint, line1);
        if (line2 > 0) {
          final p2 = Path()
            ..moveTo(w * 0.77, h * 0.23)
            ..lineTo(w * 0.23, h * 0.77);
          _drawAnimatedPath(canvas, p2, strokePaint, line2);
        }
        break;

      case ToastType.warning:
        final stemT = (glyphT / 0.68).clamp(0.0, 1.0);
        final dotT = ((glyphT - 0.62) / 0.38).clamp(0.0, 1.0);
        final stemPath = Path()
          ..moveTo(cx, h * 0.16)
          ..lineTo(cx, h * 0.56);
        _drawAnimatedPath(canvas, stemPath, strokePaint, stemT);
        if (dotT > 0) {
          canvas.drawCircle(
            Offset(cx, h * 0.80),
            2.6 * dotT,
            fillPaint,
          );
        }
        break;

      case ToastType.info:
        final dotT = (glyphT / 0.35).clamp(0.0, 1.0);
        final stemT = ((glyphT - 0.28) / 0.72).clamp(0.0, 1.0);
        if (dotT > 0) {
          canvas.drawCircle(
            Offset(cx, h * 0.20),
            2.6 * dotT,
            fillPaint,
          );
        }
        if (stemT > 0) {
          final infoStem = Path()
            ..moveTo(cx, h * 0.42)
            ..lineTo(cx, h * 0.82);
          _drawAnimatedPath(canvas, infoStem, strokePaint, stemT);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MessageGlyphPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.type != type;
  }
}
