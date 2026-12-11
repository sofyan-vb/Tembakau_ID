import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';
import 'app_toast.dart';

class BarcodeCameraScannerPage extends StatefulWidget {
  const BarcodeCameraScannerPage({super.key});

  static Future<String?> scan(BuildContext context) {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux)) {
      AppToast.show(
        context,
        title: 'Kamera Tidak Tersedia di Desktop',
        message:
            'Scan kamera tersedia di Android, iOS, macOS, dan Web. Gunakan scanner USB atau ketik kode manual di kolom barcode.',
        type: ToastType.warning,
      );
      return Future.value(null);
    }

    return Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const BarcodeCameraScannerPage(),
      ),
    );
  }

  @override
  State<BarcodeCameraScannerPage> createState() =>
      _BarcodeCameraScannerPageState();
}

class _BarcodeCameraScannerPageState extends State<BarcodeCameraScannerPage> {
  late final MobileScannerController _controller;
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = (barcode.rawValue ?? barcode.displayValue ?? '').trim();
      if (raw.isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  String _describeError(MobileScannerException error) {
    if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
      return 'Izin kamera ditolak. Aktifkan izin kamera pada pengaturan aplikasi atau tutup untuk mengetik kode manual.';
    }
    if (error.errorCode == MobileScannerErrorCode.unsupported) {
      return 'Perangkat ini tidak mendukung pemindaian kamera secara langsung.';
    }
    return error.errorDetails?.message ??
        'Kamera tidak dapat dibuka (${error.errorCode.name}).';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreenDark,
        foregroundColor: Colors.white,
        title: const Text('Scan Barcode / QR Mitra'),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final torchUnavailable =
                  !state.isInitialized ||
                  state.torchState == TorchState.unavailable;
              final torchOn = state.torchState == TorchState.on;
              final canSwitch =
                  state.isInitialized && (state.availableCameras ?? 2) >= 2;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: torchOn ? 'Matikan Lampu' : 'Nyalakan Lampu',
                    onPressed:
                        torchUnavailable ? null : () => _controller.toggleTorch(),
                    icon: Icon(
                      torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                    ),
                  ),
                  if (canSwitch)
                    IconButton(
                      tooltip: 'Ganti Kamera',
                      onPressed: () => _controller.switchCamera(),
                      icon: const Icon(Icons.cameraswitch_rounded),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.no_photography_outlined,
                            size: 46,
                            color: Colors.red.shade700,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Kamera Tidak Dapat Dibuka',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _describeError(error),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.keyboard_outlined),
                            label: const Text('Kembali ke Input Manual'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _ScannerReticlePainter(),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Arahkan kamera ke barcode atau QR Code kartu mitra bandol',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kode akan otomatis terisi & mencari data bandol.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                      label: const Text('Tutup & Ketik Manual'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cutoutWidth = (size.width * 0.74).clamp(210.0, 300.0);
    final cutoutHeight = (cutoutWidth * 0.72).clamp(160.0, 230.0);
    final center = Offset(size.width / 2, size.height * 0.43);
    final rect = Rect.fromCenter(
      center: center,
      width: cutoutWidth,
      height: cutoutHeight,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(16));

    final overlayPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.48),
    );

    final borderPaint = Paint()
      ..color = AppTheme.accentAmber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
