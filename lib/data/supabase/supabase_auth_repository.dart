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

/// Apakah [uri] membawa hasil tautan email Supabase (kode PKCE, token, atau
/// galat), di query maupun fragmen.
bool isAuthCallbackUri(Uri uri) {
  Map<String, String> frag = const {};
  if (uri.fragment.contains('=')) {
    try {
      frag = Uri.splitQueryString(uri.fragment);
    } catch (_) {}
  }
  bool has(String k) =>
      uri.queryParameters.containsKey(k) || frag.containsKey(k);
  return has('code') ||
      has('access_token') ||
      has('token_hash') ||
      has('error') ||
      has('error_code') ||
      has('error_description');
}

/// Galat tautan → kode aturan. PKCE mengikat tautan ke browser yang memintanya:
/// tanpa "code verifier" di penyimpanan lokal, tautan tak bisa ditukar.
String linkErrorReason(sb.AuthException e) =>
    e.message.toLowerCase().contains('code verifier')
    ? 'link_other_device'
    : 'link_expired';

/// Galat dari memproses tautan (bukan galat jaringan/refresh token biasa).
bool isLinkError(Object e) {
  if (e is! sb.AuthException) return false;
  final m = e.message.toLowerCase();
  return e.statusCode == 'otp_expired' ||
      e.code == 'access_denied' ||
      e.code == 'otp_expired' ||
      m.contains('code verifier') ||
      m.contains('invalid or has expired') ||
      m.contains('no code detected');
}

/// Autentikasi + profil lewat Supabase Auth dan tabel `profiles`.
class SupabaseAuthRepository implements AuthRepository {
  /// [profileLoader] hanya untuk test (mengganti pembacaan tabel `profiles`).
  SupabaseAuthRepository(
    this._c, {
    Future<Profile> Function()? profileLoader,
    DateTime Function()? now,
  }) : _loadProfile = profileLoader,
       _now = now ?? DateTime.now {
    _sub = _c.auth.onAuthStateChange.listen(_onAuth, onError: _onAuthError);
  }

  final sb.SupabaseClient _c;
  final Future<Profile> Function()? _loadProfile;
  final DateTime Function() _now;
  late final StreamSubscription<sb.AuthState> _sub;
  final _listeners = <void Function()>[];
  Profile? _user;
  AuthLink? _link;

  /// >0 selama signIn/signUp lewat kata sandi: event `signedIn`-nya bukan tautan.
  int _manual = 0;

  /// Pemuatan profil dari event auth yang sedang berjalan.
  Future<void> _adopting = Future.value();

  @override
  AuthLink? get pendingLink => _link;

  @override
  void clearPendingLink() {
    if (_link == null) return;
    _link = null;
    _notify();
  }

  /// URL pengalihan untuk tautan di email: web kembali ke origin halaman ini
  /// (harus ada di Redirect URLs; bila tidak, Supabase memakai Site URL),
  /// Android memakai tautan dalam (deep link).
  String get _redirect => kIsWeb ? Uri.base.origin : authCallbackUri;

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
    _jagaProfil();
    for (final l in [..._listeners]) {
      l();
    }
  }

  // ── Profil sendiri: segarkan bila diubah dari tempat lain (admin, perangkat lain).
  sb.RealtimeChannel? _profilCh;
  String? _profilChUid;

  void _jagaProfil() {
    if (_loadProfile != null) return; // jalur uji: tanpa realtime
    final uid = _user?.id;
    if (uid == _profilChUid) return;
    final lama = _profilCh;
    _profilCh = null;
    _profilChUid = uid;
    if (lama != null) _c.removeChannel(lama);
    if (uid == null) return;
    _profilCh = _c
        .channel('profil-$uid')
        .onPostgresChanges(
          event: sb.PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: sb.PostgresChangeFilter(
            type: sb.PostgresChangeFilterType.eq,
            column: 'id',
            value: uid,
          ),
          callback: (_) => _segarkanProfil(),
        )
        .subscribe();
  }

  Future<void> _segarkanProfil() async {
    if (_user == null) return;
    try {
      final p = await _muatProfil();
      if (_user == null) return;
      if (p.isSuspended || p.isDeleted) {
        await _c.auth.signOut();
        return;
      }
      if (p != _user) {
        _user = p;
        _notify();
      }
    } catch (_) {
      // Gagal menyegarkan: pakai profil yang ada.
    }
  }

  void _onAuth(sb.AuthState s) {
    switch (s.event) {
      case sb.AuthChangeEvent.signedOut:
        if (_user != null || _link != null) {
          _user = null;
          _link = null;
          _notify();
        }
      case sb.AuthChangeEvent.passwordRecovery:
        // Tautan reset: sesi sudah ada, tapi pengguna wajib menetapkan kata
        // sandi baru sebelum memakai app.
        _link = const AuthLink(AuthLinkEvent.passwordRecovery);
        _notify();
        _adopting = _adopt(s.session);
      case sb.AuthChangeEvent.signedIn:
        // signIn()/signUp() lewat kata sandi mengurus sesinya sendiri.
        final session = s.session;
        if (_manual > 0 || session == null) return;
        if (_user?.id == session.user.id) return;
        final dikonfirmasi = DateTime.tryParse(
          session.user.emailConfirmedAt ?? '',
        );
        final baru =
            dikonfirmasi != null &&
            _now().toUtc().difference(dikonfirmasi.toUtc()).inMinutes < 15;
        if (baru && _link == null) {
          _link = const AuthLink(AuthLinkEvent.emailConfirmed);
          _notify();
        }
        _adopting = _adopt(session);
      default:
        break;
    }
  }

  /// Galat dari proses tautan di app (mis. Android) lewat aliran auth.
  void _onAuthError(Object e) {
    if (e is sb.AuthException && isLinkError(e)) {
      _link = AuthLink(AuthLinkEvent.linkInvalid, reason: linkErrorReason(e));
      _notify();
    }
  }

  /// Muat profil untuk sesi hasil tautan. Profil tak terbaca → tetap tampilkan
  /// hasil tautan; akun yang ditangguhkan/dihapus dikeluarkan.
  Future<void> _adopt(sb.Session? session) async {
    if (session == null) return;
    try {
      final p = await _muatProfil();
      if (p.isSuspended || p.isDeleted) {
        await _c.auth.signOut();
        _user = null;
        _link = AuthLink(
          AuthLinkEvent.linkInvalid,
          reason: p.isSuspended ? 'account_suspended' : 'invalid_credentials',
        );
      } else {
        _user = p;
      }
    } catch (_) {
      // dibiarkan: restore()/signIn berikutnya mencoba lagi
    }
    _notify();
  }

  /// Tunggu event auth yang sedang diproses selesai (termasuk pemuatan profil).
  Future<void> _settle() async {
    await _adopting;
    await Future<void>.delayed(Duration.zero);
    await _adopting;
  }

  @override
  Future<void> handleAuthLink(Uri uri) async {
    if (!isAuthCallbackUri(uri)) return;
    try {
      final q = uri.queryParameters;
      final tokenHash = q['token_hash'];
      final type = q['type'];
      if (tokenHash != null && type != null) {
        // Templat email memakai `token_hash`: tak butuh code verifier, jadi
        // bisa dibuka di perangkat lain, dan tak habis dimakan pemindai tautan.
        final otp = _otpType(type);
        if (otp == null) throw sb.AuthException('Jenis tautan tidak dikenal.');
        final r = await _c.auth.verifyOTP(tokenHash: tokenHash, type: otp);
        if (r.session != null) {
          if (otp == sb.OtpType.recovery) {
            _link = const AuthLink(AuthLinkEvent.passwordRecovery);
          } else {
            _link ??= const AuthLink(AuthLinkEvent.emailConfirmed);
          }
          _adopting = _adopt(r.session);
          _notify();
        }
      } else {
        // PKCE (`?code=`) atau galat di URL; event signedIn/passwordRecovery
        // ditangani _onAuth.
        await _c.auth.getSessionFromUrl(uri);
      }
    } on sb.AuthException catch (e) {
      _link = AuthLink(AuthLinkEvent.linkInvalid, reason: linkErrorReason(e));
      _notify();
    } catch (_) {
      // Jaringan putus saat membuka tautan: lanjutkan ke layar biasa.
    }
    await _settle();
  }

  static sb.OtpType? _otpType(String t) => switch (t) {
    'recovery' => sb.OtpType.recovery,
    'signup' => sb.OtpType.signup,
    'email' => sb.OtpType.email,
    'magiclink' => sb.OtpType.magiclink,
    'invite' => sb.OtpType.invite,
    'email_change' => sb.OtpType.emailChange,
    _ => null,
  };

  Future<Profile> _muatProfil() async {
    final custom = _loadProfile;
    if (custom != null) return custom();
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw RuleViolation.code('unauthenticated');
    final row = await _c.from('profiles').select().eq('id', uid).single();
    return profileDariBaris(baris(row));
  }

  @override
  Future<void> restore() => guard(() async {
    await _settle();
    if (_c.auth.currentSession == null) return;
    if (_user != null) return; // sudah dimuat dari tautan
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
  Future<Profile> signIn({
    required String email,
    required String password,
    UserRole? role,
  }) => _manualAuth(() async {
    await _c.auth.signInWithPassword(email: email.trim(), password: password);
    final p = await _muatProfil();
    if (p.isSuspended) {
      await _c.auth.signOut();
      throw RuleViolation.code('account_suspended');
    }
    if (p.isDeleted) {
      await _c.auth.signOut();
      throw RuleViolation.code('invalid_credentials');
    }
    if (role != null && p.role != role) {
      await _c.auth.signOut();
      throw RuleViolation.code('wrong_role');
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
  }) => _manualAuth(() async {
    if (role == UserRole.admin) throw RuleViolation.code('forbidden');
    final res = await _c.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: _redirect,
      // Dibaca trigger `handle_new_user` untuk membuat baris profiles.
      data: {
        'role': role == UserRole.partner ? 'partner' : 'renter',
        'name': name.trim(),
        'phone': ?phone,
        'campus': ?campus,
      },
    );
    // Email sudah terdaftar & terkonfirmasi: Supabase menyamarkannya (tanpa
    // galat, tanpa email) dan mengembalikan user tanpa identitas.
    if (res.user?.identities?.isEmpty ?? false) {
      throw RuleViolation.code('email_taken');
    }
    // Konfirmasi email aktif → belum ada sesi.
    if (res.session == null) {
      throw RuleViolation.code('email_confirmation_required');
    }
    final p = await _muatProfil();
    _user = p;
    _notify();
    return p;
  });

  /// Jalankan alur kata sandi; event `signedIn`-nya tidak dianggap tautan.
  Future<T> _manualAuth<T>(Future<T> Function() f) {
    _manual++;
    return guard(f).whenComplete(() async {
      // Event auth dikirim lewat microtask; tunggu habis sebelum menurunkan.
      await Future<void>.delayed(Duration.zero);
      _manual--;
    });
  }

  @override
  Future<void> signOut() => guard(() async {
    await _c.auth.signOut();
    _user = null;
    _link = null;
    _notify();
  });

  @override
  Future<void> setNewPassword(String newPassword) => guard(() async {
    if (_c.auth.currentSession == null) {
      throw RuleViolation.code('session_expired');
    }
    await _c.auth.updateUser(sb.UserAttributes(password: newPassword));
    _user ??= await _muatProfil();
    _link = null;
    _notify();
  });

  @override
  Future<void> resendConfirmation(String email) => guard(
    () => _c.auth.resend(
      type: sb.OtpType.signup,
      email: email.trim(),
      emailRedirectTo: _redirect,
    ),
  );

  @override
  Future<void> resetPassword(String email) => guard(
    () => _c.auth.resetPasswordForEmail(email.trim(), redirectTo: _redirect),
  );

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
