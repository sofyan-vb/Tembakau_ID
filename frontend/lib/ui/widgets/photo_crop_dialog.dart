import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;

import '../../core/theme/app_theme.dart';

/// Dialog pemotongan foto profil dengan bingkai lingkaran interaktif (geser & zoom).
class PhotoCropDialog extends StatefulWidget {
  final Uint8List imageBytes;

  const PhotoCropDialog({super.key, required this.imageBytes});

  static Future<String?> show(
    BuildContext context, {
    required Uint8List imageBytes,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PhotoCropDialog(imageBytes: imageBytes),
    );
  }

  @override
  State<PhotoCropDialog> createState() => _PhotoCropDialogState();
}

class _PhotoCropDialogState extends State<PhotoCropDialog> {
  final GlobalKey _boundaryKey = GlobalKey();
  final TransformationController _transformCtrl = TransformationController();

  double? _imgWidth;
  double? _imgHeight;
  double _currentScale = 1.0;
  double _activeStageSize = 260.0;
  bool _initializedTransform = false;
  bool _exporting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _transformCtrl.addListener(_onTransformChanged);
    final info = img.findDecoderForData(widget.imageBytes)?.startDecode(widget.imageBytes);
    if (info != null && info.width > 0 && info.height > 0) {
      _imgWidth = info.width.toDouble();
      _imgHeight = info.height.toDouble();
    } else {
      _decodeDimensions();
    }
  }

  Future<void> _decodeDimensions() async {
    try {
      final decoded = await decodeImageFromList(widget.imageBytes);
      if (!mounted) {
        decoded.dispose();
        return;
      }
      setState(() {
        _imgWidth = decoded.width.toDouble();
        _imgHeight = decoded.height.toDouble();
      });
      decoded.dispose();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Format gambar tidak dapat dibaca.';
      });
    }
  }

  void _onTransformChanged() {
    final scale = _transformCtrl.value.getMaxScaleOnAxis();
    if ((scale - _currentScale).abs() > 0.01 && mounted) {
      setState(() {
        _currentScale = scale.clamp(1.0, 4.0);
      });
    }
  }

  void _resetCenter(double stageSize, double childW, double childH) {
    final dx = -(childW - stageSize) / 2;
    final dy = -(childH - stageSize) / 2;
    _transformCtrl.value = Matrix4.translationValues(dx, dy, 0);
    _currentScale = 1.0;
    _initializedTransform = true;
  }

  void _applyScale(double targetScale, double stageSize, double childW, double childH) {
    final clamped = targetScale.clamp(1.0, 4.0);
    final current = _transformCtrl.value;
    final oldScale = current.getMaxScaleOnAxis();
    final factor = clamped / oldScale;

    // Skalakan relatif terhadap titik tengah bingkai
    final focal = Offset(stageSize / 2, stageSize / 2);
    final tx = focal.dx - (focal.dx - current.storage[12]) * factor;
    final ty = focal.dy - (focal.dy - current.storage[13]) * factor;

    final maxDx = 0.0;
    final minDx = stageSize - childW * clamped;
    final maxDy = 0.0;
    final minDy = stageSize - childH * clamped;

    final next = Matrix4.identity()
      ..setEntry(0, 0, clamped)
      ..setEntry(1, 1, clamped)
      ..setEntry(2, 2, 1.0)
      ..setTranslationRaw(
        tx.clamp(math.min(minDx, maxDx), math.max(minDx, maxDx)),
        ty.clamp(math.min(minDy, maxDy), math.max(minDy, maxDy)),
        0,
      );
    _transformCtrl.value = next;
  }

  Future<void> _confirmCrop() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.of(context).pop(null);
        return;
      }

      final pixelRatio = (320.0 / _activeStageSize).clamp(1.0, 3.0);
      final uiImage = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
      final w = uiImage.width;
      final h = uiImage.height;
      uiImage.dispose();

      if (byteData == null) {
        if (mounted) setState(() => _exporting = false);
        return;
      }

      final rawImg = img.Image.fromBytes(
        width: w,
        height: h,
        bytes: byteData.buffer,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      );
      final resized = (w != 320 || h != 320)
          ? img.copyResize(rawImg, width: 320, height: 320)
          : rawImg;
      final jpgBytes = img.encodeJpg(resized, quality: 80);
      final dataUri = 'data:image/jpeg;base64,${base64Encode(jpgBytes)}';

      if (mounted) {
        Navigator.of(context).pop(dataUri);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _loadError = 'Gagal memproses potongan foto.';
      });
    }
  }

  @override
  void dispose() {
    _transformCtrl.removeListener(_onTransformChanged);
    _transformCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final stageSize = math.min(272.0, math.max(210.0, screenW - 96.0));
    _activeStageSize = stageSize;

    double childW = stageSize;
    double childH = stageSize;
    if (_imgWidth != null && _imgHeight != null && _imgWidth! > 0 && _imgHeight! > 0) {
      final baseScale = math.max(stageSize / _imgWidth!, stageSize / _imgHeight!);
      childW = _imgWidth! * baseScale;
      childH = _imgHeight! * baseScale;
      if (!_initializedTransform) {
        _resetCenter(stageSize, childW, childH);
      }
    }

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.crop_rounded,
                      color: AppTheme.primaryGreen,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atur Bingkai Foto',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Geser & perbesar bagian wajah yang diambil',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loadError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    _loadError!,
                    style: TextStyle(color: Colors.red.shade700),
                    textAlign: TextAlign.center,
                  ),
                )
              else if (_imgWidth == null || _imgHeight == null)
                SizedBox(
                  width: stageSize,
                  height: stageSize,
                  child: const Center(child: CircularProgressIndicator()),
                )
              else ...[
                Container(
                  width: stageSize,
                  height: stageSize,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          key: _boundaryKey,
                          child: ClipRect(
                            child: InteractiveViewer(
                              transformationController: _transformCtrl,
                              constrained: false,
                              minScale: 1.0,
                              maxScale: 4.0,
                              boundaryMargin: EdgeInsets.zero,
                              child: SizedBox(
                                width: childW,
                                height: childH,
                                child: Image.memory(
                                  widget.imageBytes,
                                  fit: BoxFit.fill,
                                  gaplessPlayback: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const IgnorePointer(
                          child: CustomPaint(
                            painter: _CropFrameOverlayPainter(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.zoom_out_rounded, size: 18, color: Colors.black54),
                    Expanded(
                      child: Slider(
                        value: _currentScale.clamp(1.0, 4.0),
                        min: 1.0,
                        max: 4.0,
                        activeColor: AppTheme.primaryGreen,
                        onChanged: _exporting
                            ? null
                            : (v) => _applyScale(v, stageSize, childW, childH),
                      ),
                    ),
                    const Icon(Icons.zoom_in_rounded, size: 18, color: Colors.black54),
                    IconButton(
                      tooltip: 'Atur Ulang Posisi',
                      onPressed: _exporting
                          ? null
                          : () => setState(() => _resetCenter(stageSize, childW, childH)),
                      icon: const Icon(Icons.restart_alt_rounded, size: 20),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed:
                          _exporting ? null : () => Navigator.of(context).pop(null),
                      child: const Text('Batal'),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                      ),
                      onPressed:
                          (_imgWidth == null || _loadError != null || _exporting)
                              ? null
                              : _confirmCrop,
                      icon: _exporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Gunakan Foto'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CropFrameOverlayPainter extends CustomPainter {
  const _CropFrameOverlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 1.5;
    final circleRect = Rect.fromCircle(center: center, radius: radius);

    // Gelapkan area di luar bingkai lingkaran foto profil
    final scrimPath = Path.combine(
      PathOperation.difference,
      Path()..addRect(fullRect),
      Path()..addOval(circleRect),
    );
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.56),
    );

    // Garis bantu tipis sepertiga di dalam lingkaran
    canvas.save();
    canvas.clipPath(Path()..addOval(circleRect));
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 0.8;
    for (final t in [1 / 3, 2 / 3]) {
      final x = circleRect.left + circleRect.width * t;
      final y = circleRect.top + circleRect.height * t;
      canvas.drawLine(Offset(x, circleRect.top), Offset(x, circleRect.bottom), gridPaint);
      canvas.drawLine(Offset(circleRect.left, y), Offset(circleRect.right, y), gridPaint);
    }
    canvas.restore();

    // Cincin utama bingkai lingkaran
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Aksen penanda sudut bingkai kotak panduan
    final bracketPaint = Paint()
      ..color = AppTheme.accentAmber.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    const len = 14.0;
    final l = circleRect.left;
    final r = circleRect.right;
    final t = circleRect.top;
    final b = circleRect.bottom;
    canvas.drawLine(Offset(l, t), Offset(l + len, t), bracketPaint);
    canvas.drawLine(Offset(l, t), Offset(l, t + len), bracketPaint);
    canvas.drawLine(Offset(r, t), Offset(r - len, t), bracketPaint);
    canvas.drawLine(Offset(r, t), Offset(r, t + len), bracketPaint);
    canvas.drawLine(Offset(l, b), Offset(l + len, b), bracketPaint);
    canvas.drawLine(Offset(l, b), Offset(l, b - len), bracketPaint);
    canvas.drawLine(Offset(r, b), Offset(r - len, b), bracketPaint);
    canvas.drawLine(Offset(r, b), Offset(r, b - len), bracketPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
