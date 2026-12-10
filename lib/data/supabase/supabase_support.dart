import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/wib.dart';

/// Perangkat bersama repository Supabase: pemetaan galat, konversi zona waktu
/// pada JSON, dan sinyal Realtime.

/// Jalankan [f] dan ubah galat Supabase jadi [RuleViolation]/[ConnectionFailure]
/// (lihat [mapBackendError]); UI tidak pernah melihat tipe Postgrest.
Future<T> guard<T>(Future<T> Function() f) async {
  try {
    return await f();
  } on RuleViolation {
    rethrow;
  } on ConnectionFailure {
    rethrow;
  } on PostgrestException catch (e) {
    throw mapBackendError(message: e.message, sqlState: e.code, cause: e);
  } on AuthException catch (e) {
    throw mapAuthError(e);
  } on StorageException catch (e) {
    throw mapBackendError(message: e.message, sqlState: e.statusCode, cause: e);
  } on ClientException {
    throw const ConnectionFailure();
  } on TimeoutException {
    throw const ConnectionFailure();
  }
}

/// Galat Supabase Auth → kode aturan yang punya pesan Indonesia.
Object mapAuthError(AuthException e) {
  final m = e.message.toLowerCase();
  final code = (e.code ?? '').toLowerCase();
  String? rule;
  if (code == 'invalid_credentials' || m.contains('invalid login')) {
    rule = 'invalid_credentials';
  } else if (code == 'user_already_exists' ||
      code == 'email_exists' ||
      m.contains('already registered')) {
    rule = 'email_taken';
  } else if (code == 'weak_password' || m.contains('password should be')) {
    rule = 'weak_password';
  } else if (code == 'email_address_invalid' || m.contains('invalid email')) {
    rule = 'invalid_email';
  } else if (code == 'email_not_confirmed' || m.contains('not confirmed')) {
    rule = 'email_confirmation_required';
  } else if (code == 'user_banned' || m.contains('banned')) {
    rule = 'account_suspended';
  } else if (code == 'otp_expired') {
    rule = 'link_expired';
  } else if (code == 'same_password' ||
      m.contains('different from the old password')) {
    rule = 'same_password';
  } else if (code == 'over_email_send_rate_limit' ||
      code == 'over_request_rate_limit' ||
      m.contains('rate limit')) {
    rule = 'rate_limited';
  } else if (code == 'session_expired' ||
      code == 'refresh_token_not_found' ||
      m.contains('jwt expired')) {
    rule = 'session_expired';
  }
  if (rule != null) return RuleViolation.code(rule);
  if (e.statusCode == '0' || m.contains('failed host lookup')) {
    return const ConnectionFailure();
  }
  return RuleViolation('unknown', e.message);
}

final _isoZona = RegExp(
  r'^\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}(:?\d{2})?)$',
);

/// Kunci yang isinya JSON bebas (jangan disentuh konversi waktu).
const _kunciBebas = {'data'};

/// Ubah semua `timestamptz` (teks ISO dengan offset) di [v] jadi jam dinding
/// WIB tanpa zona, rekursif. Domain app memakai WIB (lihat `core/wib.dart`).
dynamic keWib(dynamic v, [String? kunci]) {
  if (v is String) {
    return _isoZona.hasMatch(v)
        ? wibDariIso(v.replaceFirst(' ', 'T')).toIso8601String()
        : v;
  }
  if (v is List) return [for (final e in v) keWib(e)];
  if (v is Map) {
    return {
      for (final e in v.entries)
        e.key as String: _kunciBebas.contains(e.key)
            ? e.value
            : keWib(e.value, e.key as String),
    };
  }
  return v;
}

/// Baris PostgREST → Map siap `fromJson` (waktu sudah WIB).
Map<String, dynamic> baris(Object? row) =>
    Map<String, dynamic>.from(keWib(row) as Map);

List<Map<String, dynamic>> daftarBaris(Object? rows) => [
  for (final r in rows as List) baris(r),
];

/// Isi `DateTime` WIB → teks UTC untuk parameter RPC/insert.
String? waktuKeServer(DateTime? w) => w == null ? null : wibKeIso(w);

/// Sinyal "ada perubahan" dari Realtime (Postgres Changes) untuk [tables].
/// Langganan dibuat saat ada pendengar pertama dan ditutup saat tak ada.
class RealtimeSignal {
  RealtimeSignal(this._client, this._tables, {String? name})
    : _name = name ?? 'sig-${_tables.join('-')}';

  final SupabaseClient _client;
  final List<String> _tables;
  final String _name;
  RealtimeChannel? _channel;
  late final StreamController<void> _ctrl = StreamController<void>.broadcast(
    onListen: _buka,
    onCancel: _tutup,
  );

  Stream<void> get stream => _ctrl.stream;

  void _buka() {
    var ch = _client.channel(_name);
    for (final t in _tables) {
      ch = ch.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: t,
        callback: (_) {
          if (!_ctrl.isClosed) _ctrl.add(null);
        },
      );
    }
    _channel = ch..subscribe();
  }

  void _tutup() {
    if (_ctrl.hasListener) return;
    final ch = _channel;
    _channel = null;
    if (ch != null) _client.removeChannel(ch);
  }
}
