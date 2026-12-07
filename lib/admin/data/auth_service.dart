import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../domain/enums.dart';

/// Admin yang sedang masuk (baris `profiles` ber-role admin).
class AdminUser {
  const AdminUser({
    required this.id,
    required this.nama,
    required this.email,
    this.jabatan = 'Operasional',
  });

  final String id;
  final String nama;
  final String email;
  final String jabatan;
}

/// Autentikasi dashboard admin. Dipakai GoRouter (`refreshListenable`)
/// untuk mengarahkan ke `/login` saat belum masuk.
///
/// Implementasi Supabase (tahap 2):
/// - [masuk]: `auth.signInWithPassword`, lalu baca `profiles.role`. Bila
///   bukan `admin`, panggil `signOut` dan lempar [RuleViolation]
///   "Akun ini tidak punya akses admin."
/// - [pengguna]: diisi dari `onAuthStateChange` + baris `profiles`, jadi sesi
///   tetap ada setelah halaman dimuat ulang.
/// - [keluar]: `auth.signOut`.
/// Tidak ada pendaftaran: akun admin dibuat manual di dashboard Supabase.
abstract class AuthService extends ChangeNotifier {
  AdminUser? get pengguna;

  bool get sudahMasuk => pengguna != null;

  /// Lempar [RuleViolation] berisi pesan untuk admin bila gagal.
  Future<void> masuk({required String email, required String sandi});

  Future<void> keluar();

  /// Teks bantuan di halaman masuk (mis. akun demo). Null di produksi.
  String? get petunjuk => null;
}

/// Autentikasi lewat [AuthRepository] bersama (`deps.auth`): dummy di mode
/// pengembangan, Supabase Auth di produksi. Sesi admin = profil ber-role
/// `admin`; akun lain ditolak.
class RepoAuthService extends AuthService {
  RepoAuthService() {
    deps.auth.addListener(_berubah);
  }

  static const emailDemo = 'admin@rapatin.id';
  static const sandiDemo = 'rapatin-demo';

  void _berubah() => notifyListeners();

  @override
  AdminUser? get pengguna {
    final p = deps.auth.currentUser;
    if (p == null || p.role != UserRole.admin) return null;
    return AdminUser(id: p.id, nama: p.name, email: p.email);
  }

  @override
  String? get petunjuk => deps.auth.demoHint;

  @override
  Future<void> masuk({required String email, required String sandi}) async {
    final p = await deps.auth.signIn(email: email.trim(), password: sandi);
    if (p.role != UserRole.admin) {
      await deps.auth.signOut();
      throw const RuleViolation(
        'forbidden',
        'Akun ini tidak punya akses admin.',
      );
    }
  }

  @override
  Future<void> keluar() => deps.auth.signOut();

  @override
  void dispose() {
    deps.auth.removeListener(_berubah);
    super.dispose();
  }
}
