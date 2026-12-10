import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/admin_model.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/status_banner.dart';
import '../../widgets/user_avatar_widget.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  List<AdminUserItem> _users = [];
  bool _loading = true;
  String? _error;
  String _roleFilter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await context.read<AuthProvider>().adminService.fetchUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openUserForm({AdminUserItem? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AdminUserFormDialog(existing: existing),
    );
    if (saved == true && mounted) {
      context.read<AuthProvider>().notifyDataChanged();
      await _loadUsers();
    }
  }

  Future<void> _toggleActive(AdminUserItem user, bool nextActive) async {
    final auth = context.read<AuthProvider>();
    try {
      await auth.adminService.updateUser(id: user.id, isActive: nextActive);
      if (!mounted) return;
      auth.notifyDataChanged();
      AppToast.show(
        context,
        title: nextActive ? 'Akses Diaktifkan' : 'Akses Dinonaktifkan',
        message: '${user.nama} (${user.username}) sekarang ${nextActive ? "aktif" : "nonaktif"}.',
        type: nextActive ? ToastType.success : ToastType.warning,
      );
      await _loadUsers();
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        title: 'Gagal Mengubah Akses',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  Future<void> _deleteUser(AdminUserItem user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengguna?'),
        content: Text(
          'Hapus akun ${user.nama} (@${user.username}) secara permanen?',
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
    if (confirm != true || !mounted) return;

    final auth = context.read<AuthProvider>();
    try {
      await auth.adminService.deleteUser(user.id);
      if (!mounted) return;
      auth.notifyDataChanged();
      AppToast.show(
        context,
        title: 'Pengguna Dihapus',
        message: 'Akun @${user.username} berhasil dihapus.',
        type: ToastType.success,
        iconKind: MessageIconKind.delete,
      );
      await _loadUsers();
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        title: 'Tidak Dapat Menghapus',
        message: e.message,
        type: ToastType.error,
      );
    }
  }

  Color _roleColor(String role) {
    return switch (role) {
      'admin' => Colors.indigo,
      'pemilik' => AppTheme.accentAmber,
      _ => AppTheme.primaryGreen,
    };
  }

  String _roleLabel(String role) {
    return switch (role) {
      'admin' => 'ADMIN',
      'pemilik' => 'PEMILIK GUDANG',
      _ => 'PETUGAS GUDANG',
    };
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().currentUser?.id;
    final filtered = _users.where((u) {
      if (_roleFilter != 'all' && u.role != _roleFilter) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return u.nama.toLowerCase().contains(q) ||
            u.username.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Manajemen Akses Pengguna',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Ubah peran (Pemilik / Petugas / Admin), aktif/nonaktif login, atau reset password.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () => _openUserForm(),
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('Tambah Pengguna'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _search = v.trim()),
            decoration: const InputDecoration(
              labelText: 'Cari nama atau username',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _roleFilter == 'all',
                onSelected: (_) => setState(() => _roleFilter = 'all'),
              ),
              ChoiceChip(
                label: const Text('Pemilik'),
                selected: _roleFilter == 'pemilik',
                onSelected: (_) => setState(() => _roleFilter = 'pemilik'),
              ),
              ChoiceChip(
                label: const Text('Petugas'),
                selected: _roleFilter == 'petugas',
                onSelected: (_) => setState(() => _roleFilter = 'petugas'),
              ),
              ChoiceChip(
                label: const Text('Admin'),
                selected: _roleFilter == 'admin',
                onSelected: (_) => setState(() => _roleFilter = 'admin'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(36),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            StatusErrorCard(message: _error!, onRetry: _loadUsers)
          else if (filtered.isEmpty)
            const EmptyStateCard(
              icon: Icons.people_outline,
              title: 'Pengguna Tidak Ditemukan',
              subtitle: 'Tidak ada akun yang cocok dengan filter saat ini.',
            )
          else
            ...filtered.map((u) {
              final isSelf = u.id == currentUserId;
              final roleColor = _roleColor(u.role);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UserAvatarWidget(
                            fotoProfil: u.fotoProfil,
                            radius: 21,
                            onDarkBackground: false,
                            showRing: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  u.nama + (isSelf ? ' (Anda)' : ''),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '@${u.username} • ${u.shift} • ${u.transaksiCount} transaksi',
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
                          Switch.adaptive(
                            value: u.isActive,
                            onChanged:
                                isSelf ? null : (val) => _toggleActive(u, val),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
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
                              _roleLabel(u.role),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: roleColor,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: u.isActive
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              u.isActive ? 'AKTIF' : 'NONAKTIF',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: u.isActive
                                    ? Colors.green.shade800
                                    : Colors.red.shade800,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openUserForm(existing: u),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: const Text('Ubah Akses'),
                          ),
                          if (!isSelf)
                            IconButton(
                              tooltip: 'Hapus pengguna',
                              onPressed: () => _deleteUser(u),
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.shade600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AdminUserFormDialog extends StatefulWidget {
  final AdminUserItem? existing;

  const _AdminUserFormDialog({this.existing});

  @override
  State<_AdminUserFormDialog> createState() => _AdminUserFormDialogState();
}

class _AdminUserFormDialogState extends State<_AdminUserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _shiftCtrl;
  final _passwordCtrl = TextEditingController();
  late String _role;
  late bool _isActive;
  String? _fotoProfil;
  bool _fotoChanged = false;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.existing?.nama ?? '');
    _usernameCtrl = TextEditingController(
      text: widget.existing?.username ?? '',
    );
    _shiftCtrl = TextEditingController(
      text: widget.existing?.shift ?? 'Shift Pagi',
    );
    _role = widget.existing?.role ?? 'petugas';
    _isActive = widget.existing?.isActive ?? true;
    _fotoProfil = widget.existing?.fotoProfil;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _usernameCtrl.dispose();
    _shiftCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    final auth = context.read<AuthProvider>();
    final admin = auth.adminService;
    try {
      if (_isEdit) {
        await admin.updateUser(
          id: widget.existing!.id,
          nama: _namaCtrl.text,
          role: _role,
          shift: _shiftCtrl.text,
          isActive: _isActive,
          password: _passwordCtrl.text.isEmpty ? null : _passwordCtrl.text,
          fotoProfil: _fotoProfil,
          updateFoto: _fotoChanged,
        );
        if (widget.existing!.id == auth.currentUser?.id) {
          await auth.refreshCurrentUser();
        }
      } else {
        await admin.createUser(
          nama: _namaCtrl.text,
          username: _usernameCtrl.text,
          password: _passwordCtrl.text,
          role: _role,
          shift: _shiftCtrl.text,
          isActive: _isActive,
          fotoProfil: _fotoProfil,
        );
      }
      if (!mounted) return;
      AppToast.show(
        context,
        title: _isEdit ? 'Akses Diperbarui' : 'Pengguna Ditambahkan',
        message: _isEdit
            ? 'Perubahan akun ${_namaCtrl.text.trim()} tersimpan.'
            : 'Akun @${_usernameCtrl.text.trim()} berhasil dibuat.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AuthProvider>().currentUser?.id;
    final isSelf = _isEdit && widget.existing!.id == currentUserId;

    return AlertDialog(
      title: Text(_isEdit ? 'Ubah Akses Pengguna' : 'Tambah Pengguna Baru'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(color: Colors.red.shade800, fontSize: 13),
                    ),
                  ),
                ],
                Row(
                  children: [
                    UserAvatarWidget(
                      fotoProfil: _fotoProfil,
                      radius: 28,
                      onDarkBackground: false,
                      showRing: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _saving
                                ? null
                                : () async {
                                    final picked = await ProfilePhotoPicker
                                        .pickImageAsDataUri(context);
                                    if (picked != null && mounted) {
                                      setState(() {
                                        _fotoProfil = picked;
                                        _fotoChanged = true;
                                      });
                                    }
                                  },
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 16,
                            ),
                            label: Text(
                              _fotoProfil == null ? 'Pilih Foto' : 'Ganti Foto',
                            ),
                          ),
                          if (_fotoProfil != null && _fotoProfil!.isNotEmpty)
                            TextButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () {
                                      setState(() {
                                        _fotoProfil = null;
                                        _fotoChanged = true;
                                      });
                                    },
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 16,
                              ),
                              label: const Text('Hapus'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red.shade700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usernameCtrl,
                  enabled: !_isEdit,
                  decoration: const InputDecoration(
                    labelText: 'Username *',
                    hintText: 'Huruf/angka tanpa spasi',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Username wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Peran / Hak Akses'),
                  items: const [
                    DropdownMenuItem(
                      value: 'pemilik',
                      child: Text('Pemilik Gudang (Pantau Usaha & Laporan)'),
                    ),
                    DropdownMenuItem(
                      value: 'petugas',
                      child: Text('Petugas Sortir (Pos Timbang & Sortir)'),
                    ),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text('Admin Sistem (Kelola Akses & Layanan)'),
                    ),
                  ],
                  onChanged: isSelf
                      ? null
                      : (v) {
                          if (v != null) setState(() => _role = v);
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _shiftCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Shift / Keterangan',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _isEdit
                        ? 'Reset Password (kosongkan jika tetap)'
                        : 'Password Awal *',
                  ),
                  validator: (v) {
                    if (!_isEdit && (v == null || v.length < 6)) {
                      return 'Password minimal 6 karakter.';
                    }
                    if (_isEdit && v != null && v.isNotEmpty && v.length < 6) {
                      return 'Password baru minimal 6 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Status Akun Aktif (Boleh Login)'),
                  value: _isActive,
                  onChanged: isSelf
                      ? null
                      : (val) => setState(() => _isActive = val),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_isEdit ? 'Simpan Perubahan' : 'Buat Akun'),
        ),
      ],
    );
  }
}
