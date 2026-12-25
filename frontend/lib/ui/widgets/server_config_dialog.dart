import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import 'app_toast.dart';

class ServerConfigDialog extends StatefulWidget {
  final String initialUrl;

  const ServerConfigDialog({super.key, required this.initialUrl});

  static Future<bool> showAndSave(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final auth = context.read<AuthProvider>();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => ServerConfigDialog(initialUrl: auth.baseUrl),
    );
    if (result != null && result.trim().isNotEmpty && context.mounted) {
      await auth.updateBaseUrl(result);
      if (!context.mounted) return true;
      await AppToast.show(
        context,
        title: 'Server API Diperbarui',
        message: 'Terhubung ke ${auth.baseUrl}',
        type: ToastType.success,
        iconKind: MessageIconKind.server,
      );
      return true;
    }
    return false;
  }

  @override
  State<ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<ServerConfigDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _closeWith(String? value) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(value);
  }

  void _selectPreset(String url) {
    setState(() {
      _ctrl.text = url;
    });
  }

  Widget _presetChip(String label, String url) {
    final selected = _ctrl.text.trim() == url;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.16),
      labelStyle: TextStyle(
        color: selected ? AppTheme.primaryGreenDark : Colors.grey.shade800,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => _selectPreset(url),
    );
  }

  Widget _guideBullet(String text) {
    final style = TextStyle(
      fontSize: 11.5,
      color: Colors.grey.shade800,
      height: 1.4,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 12,
            child: Text('•', style: style),
          ),
          Expanded(
            child: Text(text, style: style),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      title: const Text('Pengaturan URL Server API'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _ctrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Alamat Server API Laravel',
                  hintText: AppConfig.railwayProductionBaseUrl,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Pilih Alamat Server API:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _presetChip(
                    'Cloud Railway (Online)',
                    AppConfig.railwayProductionBaseUrl,
                  ),
                  _presetChip(
                    'HP 1 Wi-Fi (192.168.1.6)',
                    AppConfig.lanWifiBaseUrl,
                  ),
                  _presetChip(
                    'Hotspot HP (192.168.43.1)',
                    AppConfig.hotspotAndroidBaseUrl,
                  ),
                  _presetChip(
                    'HP Kabel USB / Laptop (127.0.0.1)',
                    AppConfig.localLoopbackBaseUrl,
                  ),
                  _presetChip(
                    'Emulator Android (10.0.2.2)',
                    AppConfig.androidEmulatorBaseUrl,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceCream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panduan Pengisian:',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    _guideBullet(
                      'Cloud Railway (Online): server produksi aktif tanpa perlu laptop/Wi-Fi lokal.',
                    ),
                    _guideBullet(
                      'HP Fisik 1 Wi-Fi: pilih 192.168.1.6 (jika ganti Wi-Fi, ubah angka IP sesuai IPv4 Wi-Fi di laptop).',
                    ),
                    _guideBullet(
                      'Hotspot HP: pilih 192.168.43.1 (sesuaikan jika IP gateway hotspot berbeda).',
                    ),
                    _guideBullet(
                      'Kabel USB (adb reverse) / Web / Windows: pilih 127.0.0.1.',
                    ),
                    _guideBullet(
                      'Emulator Android: pilih 10.0.2.2.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _closeWith(null),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => _closeWith(_ctrl.text),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
