import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/errors.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/enums.dart';
import '../repositories/repositories.dart';
import 'mappers.dart';
import 'supabase_support.dart';

/// Tujuan tautan konfirmasi email di Android; harus terdaftar di Supabase →
/// Authentication → URL Configuration → Redirect URLs.
const authCallbackUri = 'rapatin://auth-callback';

/// Autentikasi + profil lewat Supabase Auth dan tabel `profiles`.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._c) {
    _sub = _c.auth.onAuthStateChange.listen(_onAuth);
  }

  final sb.SupabaseClient _c;
  late final StreamSubscription<sb.AuthState> _sub;
  final _listeners = <void Function()>[];
  Profile? _user;

  @override
  Profile? get currentUser => _user;

  /// Tidak ada akun demo di produksi.
  @override
  String? get demoHint => null;

  @override
  void addListener(void Function() l) => _listeners.add(l);

  @override
  void removeListener(void Function() l) => _listeners.remove(l);

  void _notify() {
    for (final l in [..._listeners]) {
      l();
    }
  }

  Future<void> _onAuth(sb.AuthState s) async {
    if (s.event == sb.AuthChangeEvent.signedOut) {
      if (_user != null) {
        _user = null;
        _notify();
      }
    }
  }

  Future<Profile> _muatProfil() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw RuleViolation.code('unauthenticated');
    final row = await _c.from('profiles').select().eq('id', uid).single();
    return profileDariBaris(baris(row));
  }

  @override
  Future<void> restore() => guard(() async {
    if (_c.auth.currentSession == null) return;
    try {
      final p = await _muatProfil();
      if (p.isSuspended || p.isDeleted) {
        await _c.auth.signOut();
        return;
      }
      _user = p;
      _notify();
    } on sb.PostgrestException {
      // Sesi tersimpan tetapi profil tak terbaca: perlakukan sebagai keluar.
      await _c.auth.signOut();
    }
  });

  @override
  Future<Profile> signIn({required String email, required String password}) =>
      guard(() async {
        await _c.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        final p = await _muatProfil();
        if (p.isSuspended) {
          await _c.auth.signOut();
          throw RuleViolation.code('account_suspended');
        }
        if (p.isDeleted) {
          await _c.auth.signOut();
          throw RuleViolation.code('invalid_credentials');
        }
        _user = p;
        _notify();
        return p;
      });

  @override
  Future<Profile> signUp({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    String? phone,
    String? campus,
  }) => guard(() async {
    if (role == UserRole.admin) throw RuleViolation.code('forbidden');
    final res = await _c.auth.signUp(
      email: email.trim(),
      password: password,
      // Tautan konfirmasi membuka app (Android); web memakai Site URL.
      emailRedirectTo: kIsWeb ? null : authCallbackUri,
      // Dibaca trigger `handle_new_user` untuk membuat baris profiles.
      data: {
        'role': role == UserRole.partner ? 'partner' : 'renter',
        'name': name.trim(),
        'phone': ?phone,
        'campus': ?campus,
      },
    );
    // Konfirmasi email aktif → belum ada sesi.
    if (res.session == null) {
      throw RuleViolation.code('email_confirmation_required');
    }
    final p = await _muatProfil();
    _user = p;
    _notify();
    return p;
  });

  @override
  Future<void> signOut() => guard(() async {
    await _c.auth.signOut();
    _user = null;
    _notify();
  });

  @override
  Future<void> resetPassword(String email) =>
      guard(() => _c.auth.resetPasswordForEmail(email.trim()));

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) => guard(() async {
    final email = _c.auth.currentUser?.email;
    if (email == null) throw RuleViolation.code('unauthenticated');
    // Verifikasi kata sandi lama dengan masuk ulang (sesi sama).
    await _c.auth.signInWithPassword(email: email, password: currentPassword);
    await _c.auth.updateUser(sb.UserAttributes(password: newPassword));
  });

  @override
  Future<Profile> updateProfile(Profile p) => guard(() async {
    final cur = _user;
    if (cur == null || cur.id != p.id) throw RuleViolation.code('forbidden');
    // Peran, email, rekening, dan kolom arsip tidak dikirim (dijaga trigger).
    await _c
        .from('profiles')
        .update({
          'name': p.name.trim(),
          'phone': p.phone,
          'campus': p.campus,
          'partner_position': p.partnerPosition,
          'avatar_path': p.avatarPath,
        })
        .eq('id', p.id);
    final baru = await _muatProfil();
    _user = baru;
    _notify();
    return baru;
  });

  @override
  Future<void> deleteAccount() => guard(() async {
    await _c.rpc('delete_account');
    await _c.auth.signOut();
    _user = null;
    _notify();
  });

  @override
  Future<Profile> updatePayoutAccount(BankAccount a) => guard(() async {
    await _c.rpc(
      'set_payout_account',
      params: {
        'p_bank': a.bank,
        'p_account_number': a.accountNumber ?? '',
        'p_account_name': a.accountName,
      },
    );
    final baru = await _muatProfil();
    _user = baru;
    _notify();
    return baru;
  });

  void dispose() => _sub.cancel();
}
