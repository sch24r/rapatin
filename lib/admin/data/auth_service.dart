import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import 'admin_repository.dart';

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
///   bukan `admin`, panggil `signOut` dan lempar [AdminRepoException]
///   "Akun ini tidak punya akses admin."
/// - [pengguna]: diisi dari `onAuthStateChange` + baris `profiles`, jadi sesi
///   tetap ada setelah halaman dimuat ulang.
/// - [keluar]: `auth.signOut`.
/// Tidak ada pendaftaran: akun admin dibuat manual di dashboard Supabase.
abstract class AuthService extends ChangeNotifier {
  AdminUser? get pengguna;

  bool get sudahMasuk => pengguna != null;

  /// Lempar [AdminRepoException] berisi pesan untuk admin bila gagal.
  Future<void> masuk({required String email, required String sandi});

  Future<void> keluar();

  /// Teks bantuan di halaman masuk (mis. akun demo). Null di produksi.
  String? get petunjuk => null;
}

/// Autentikasi tiruan untuk pengembangan, sebelum Supabase tersambung.
///
/// Sesi hanya di memori: memuat ulang halaman berarti harus masuk lagi.
class DummyAuthService extends AuthService {
  DummyAuthService({this.jeda = const Duration(milliseconds: 600)});

  final Duration jeda;

  static const emailDemo = 'admin@rapatin.id';
  static const sandiDemo = 'rapatin-demo';

  AdminUser? _pengguna;

  @override
  AdminUser? get pengguna => _pengguna;

  @override
  String get petunjuk => 'Mode demo. Masuk dengan $emailDemo / $sandiDemo';

  @override
  Future<void> masuk({required String email, required String sandi}) async {
    await Future<void>.delayed(jeda);
    if (email.trim().toLowerCase() != emailDemo || sandi != sandiDemo) {
      throw const AdminRepoException('Email atau kata sandi salah.');
    }
    // Jembatan sementara: halaman baru memakai repo bersama (AppDependencies).
    if (getIt.isRegistered<AppDependencies>()) {
      await deps.auth.signIn(email: emailDemo, password: sandiDemo);
    }
    _pengguna = const AdminUser(
      id: 'admin-demo',
      nama: 'Admin Rapatin',
      email: emailDemo,
    );
    notifyListeners();
  }

  @override
  Future<void> keluar() async {
    if (getIt.isRegistered<AppDependencies>()) await deps.auth.signOut();
    _pengguna = null;
    notifyListeners();
  }
}
