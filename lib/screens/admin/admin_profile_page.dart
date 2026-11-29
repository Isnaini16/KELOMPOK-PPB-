import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui_widgets.dart';
import '../../services/auth_service.dart';

/// Tab "Profil" pada dashboard admin (dipindahkan dari admin_shell.dart agar
/// pekerjaan akun/profil terpisah dari pekerjaan pengajuan & ruangan).
class AdminProfilePanel extends StatelessWidget {
  const AdminProfilePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Admin belum login.'));
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('admins')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text(authErrorMessage(snap.error!)));
        }
        final name = snap.data?.data()?['nama']?.toString() ?? 'Admin JPTK';
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 47,
              backgroundColor: Color(0xFFE8D8FA),
              child: Icon(Icons.workspace_premium, color: Palette.primary, size: 55),
            ),
            const SizedBox(height: 11),
            Center(
              child: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ),
            Center(
              child: Text(
                user.email ?? '',
                style: const TextStyle(color: Palette.softInk, fontSize: 12),
              ),
            ),
            const SizedBox(height: 23),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined, color: Palette.primary),
                    title: const Text('Ubah Profil'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _rename(context, name),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_outline, color: Palette.primary),
                    title: const Text('Ganti Password'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _reset(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Palette.danger),
                    title: const Text('Keluar', style: TextStyle(color: Palette.danger)),
                    onTap: () => _logout(context),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu login kembali untuk mengelola pengajuan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AuthService().logout();
    } catch (e) {
      if (context.mounted) showSnack(context, authErrorMessage(e));
    }
  }

  Future<void> _rename(BuildContext context, String name) async {
    final ctrl = TextEditingController(text: name);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Nama Admin'),
        content: TextField(controller: ctrl, maxLength: 80),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result == null) return;
    if (result.isEmpty) {
      if (context.mounted) showSnack(context, 'Nama tidak boleh kosong.');
      return;
    }
    try {
      await AuthService().updateName(result);
      if (context.mounted) showSnack(context, 'Profil berhasil diperbarui.');
    } catch (e) {
      if (context.mounted) {
        showSnack(context, 'Gagal mengubah profil: ${authErrorMessage(e)}');
      }
    }
  }

  Future<void> _reset(BuildContext context) async {
    try {
      await AuthService().resetPassword();
      if (context.mounted) {
        showSnack(
          context,
          'Email pengaturan ulang kata sandi sudah dikirim. Periksa inbox.',
        );
      }
    } catch (e) {
      if (context.mounted) showSnack(context, 'Gagal: ${authErrorMessage(e)}');
    }
  }
}
