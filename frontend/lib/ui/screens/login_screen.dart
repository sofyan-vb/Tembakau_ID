import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../widgets/app_toast.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      AppToast.show(
        context,
        message: 'Lengkapi username dan password terlebih dahulu.',
        type: ToastType.warning,
      );
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      username: _usernameCtrl.text,
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      AppToast.show(
        context,
        title: 'Login Berhasil',
        message: 'Selamat datang, ${auth.currentUser?.nama ?? "Pengguna"}.',
        type: ToastType.success,
      );
    } else if (auth.errorMessage != null) {
      AppToast.show(
        context,
        title: 'Login Gagal',
        message: auth.errorMessage!,
        type: ToastType.error,
      );
    }
  }

  Future<void> _showServerConfigDialog() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final auth = context.read<AuthProvider>();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _ServerConfigDialog(initialUrl: auth.baseUrl),
    );
    if (result != null && result.trim().isNotEmpty && mounted) {
      await auth.updateBaseUrl(result);
      if (!mounted) return;
      AppToast.show(
        context,
        title: 'Server API Diperbarui',
        message: 'Terhubung ke ${auth.baseUrl}',
        type: ToastType.success,
        iconKind: MessageIconKind.server,
      );
    }
  }

  void _fillDemoAccount(String username) {
    _usernameCtrl.text = username;
    _passwordCtrl.text = 'password123';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppTheme.heroGradient,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/logo_tembakauid.png',
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConfig.appName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                AppConfig.appSubtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      border: Border(
                        left: BorderSide(color: AppTheme.borderSoft),
                        right: BorderSide(color: AppTheme.borderSoft),
                        bottom: BorderSide(color: AppTheme.borderSoft),
                      ),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (auth.errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: Colors.red.shade700,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      auth.errorMessage!,
                                      style: TextStyle(
                                        color: Colors.red.shade800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          TextFormField(
                            controller: _usernameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (val) =>
                                (val == null || val.trim().isEmpty)
                                    ? 'Username wajib diisi.'
                                    : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                            validator: (val) => (val == null || val.isEmpty)
                                ? 'Password wajib diisi.'
                                : null,
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: auth.isBusy ? null : _submit,
                            icon: auth.isBusy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.login),
                            label: const Text('Masuk'),
                          ),
                          const SizedBox(height: 18),
                          const Divider(),
                          const SizedBox(height: 10),
                          Text(
                            'Isi Cepat Akun Uji:',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _fillDemoAccount('admin'),
                                icon: const Icon(
                                  Icons.admin_panel_settings_outlined,
                                  size: 16,
                                ),
                                label: const Text('Admin Sistem'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _fillDemoAccount('samsul'),
                                icon: const Icon(
                                  Icons.insights_outlined,
                                  size: 16,
                                ),
                                label: const Text('Pemilik Gudang'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _fillDemoAccount('petugas'),
                                icon:
                                    const Icon(Icons.scale_outlined, size: 16),
                                label: const Text('Petugas Sortir'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: _showServerConfigDialog,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceCream,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderSoft),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.dns_outlined,
                                    size: 16,
                                    color: Colors.grey.shade700,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'API: ${auth.baseUrl}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Ubah',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.primaryGreen,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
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
}

class _ServerConfigDialog extends StatefulWidget {
  final String initialUrl;

  const _ServerConfigDialog({required this.initialUrl});

  @override
  State<_ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<_ServerConfigDialog> {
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
