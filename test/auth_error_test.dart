import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peminjaman_ruang_jptk/services/auth_service.dart';

// Menggantikan test/widget_test.dart bawaan yang tidak bisa dikompilasi.
// Jalankan: flutter test test/auth_error_test.dart
void main() {
  group('authErrorMessage', () {
    test('kredensial salah', () {
      for (final code in ['wrong-password', 'user-not-found', 'invalid-credential']) {
        expect(
          authErrorMessage(FirebaseAuthException(code: code)),
          'Email atau password salah.',
        );
      }
    });

    test('email tidak valid', () {
      expect(
        authErrorMessage(FirebaseAuthException(code: 'invalid-email')),
        'Format email tidak valid.',
      );
    });

    test('terlalu banyak percobaan dan tanpa koneksi', () {
      expect(
        authErrorMessage(FirebaseAuthException(code: 'too-many-requests')),
        contains('Terlalu banyak percobaan'),
      );
      expect(
        authErrorMessage(FirebaseAuthException(code: 'network-request-failed')),
        'Tidak ada koneksi internet.',
      );
    });

    test('Exception biasa tampil tanpa awalan "Exception: "', () {
      expect(
        authErrorMessage(Exception('Akun ini tidak memiliki hak akses admin.')),
        'Akun ini tidak memiliki hak akses admin.',
      );
    });

    test('kode tidak dikenal tetap menampilkan kodenya', () {
      expect(
        authErrorMessage(FirebaseAuthException(code: 'xyz')),
        contains('xyz'),
      );
    });
  });
}
