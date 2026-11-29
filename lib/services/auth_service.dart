
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Mengubah error Firebase / Exception menjadi pesan yang mudah dipahami.
String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return 'Terjadi kesalahan autentikasi (${error.code}).';
    }
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Akun tidak memiliki izin membaca data admin.';
      case 'unavailable':
        return 'Server tidak dapat dihubungi. Periksa koneksi internet.';
      default:
        return 'Terjadi kesalahan (${error.code}).';
    }
  }
  final text = error.toString();
  return text.startsWith('Exception: ') ? text.substring(11) : text;
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Stream<User?> get users => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<bool> isCurrentUserAdmin() async {
    final u = _auth.currentUser;
    if (u == null) return false;
    final snap = await _db.collection('admins').doc(u.uid)
      .get(const GetOptions(source: Source.server));
    return snap.data()?['role'] == 'admin' && snap.data()?['is_active'] == true;
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    try {
      if (!await isCurrentUserAdmin()) throw Exception('Akun ini tidak memiliki hak akses admin.');
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }
  Future<void> logout() => _auth.signOut();
  Future<void> resetPassword() async {
    final email = _auth.currentUser?.email;
    if (email == null) throw Exception('Email admin tidak ditemukan.');
    await _auth.sendPasswordResetEmail(email: email);
  }
  Future<void> updateName(String name) async {
    final u = _auth.currentUser;
    if (u == null) throw Exception('Admin belum login.');
    final clean = name.trim();
    if (clean.isEmpty) throw Exception('Nama tidak boleh kosong.');
    if (clean.length > 80) throw Exception('Nama maksimal 80 karakter.');
    await _db.collection('admins').doc(u.uid).update({'nama': clean});
  }
}
