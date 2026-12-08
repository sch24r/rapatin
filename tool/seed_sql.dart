// Membangkitkan supabase/seed.sql dari SeedData (satu sumber dengan demo
// in-memory). Dijalankan oleh tool/gen_seed.dart; diuji di test/seed_sql_test.dart.
//
// Waktu relatif: SeedData dijalankan dua kali dengan "sekarang" berbeda 67
// menit pada hari yang sama. Nilai yang tidak berubah → relatif terhadap
// tengah malam WIB hari ini (`seed_anchor.d`); yang bergeser 67 menit →
// relatif terhadap `now()` (`seed_anchor.n`).
import 'dart:convert';

import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/data/dummy/seed_data.dart';

final _genNowA = DateTime(2026, 12, 7, 10);
final _genNowB = _genNowA.add(const Duration(minutes: 67));

InMemoryBackend _load(DateTime now) {
  final b = InMemoryBackend(clock: () => now);
  SeedData.load(b, now: now);
  return b;
}

final _iso = RegExp(r'^\d{4}-\d\d-\d\dT');

String _q(String s) => "'${s.replaceAll("'", "''")}'";

String _interval(Duration d) => "interval '${d.inSeconds} seconds'";

String _ts(String a, String b) {
  final ta = DateTime.parse(a);
  final tb = DateTime.parse(b);
  if (ta == tb) {
    final mid = DateTime(_genNowA.year, _genNowA.month, _genNowA.day);
    return '(select d from seed_anchor) + ${_interval(ta.difference(mid))}';
  }
  if (tb.difference(ta) == const Duration(minutes: -67) ||
      ta.difference(tb) == const Duration(minutes: 67) ||
      tb.difference(ta) == const Duration(minutes: 67)) {
    return '(select n from seed_anchor) + ${_interval(ta.difference(_genNowA))}';
  }
  throw StateError('Waktu tidak konsisten antara dua run: $a vs $b');
}

String _arr(List list, String type) {
  if (list.isEmpty) return "'{}'::$type";
  final items = list.map((e) => e is num ? '$e' : _q('$e')).join(', ');
  return 'array[$items]::$type';
}

const _arrayTypes = {
  'facilities': 'public.facility[]',
  'photos': 'text[]',
  'closed_weekdays': 'integer[]',
  'weekdays': 'integer[]',
  'evidence_paths': 'text[]',
  'partner_evidence_paths': 'text[]',
  'labels': 'text[]',
};

String _value(String key, Object? a, Object? b) {
  if (a is String && _iso.hasMatch(a)) return _ts(a, b as String);
  if (a is String) return _q(a);
  if (a is bool) return '$a';
  if (a is num) return '$a';
  if (a is List) return _arr(a, _arrayTypes[key] ?? 'text[]');
  if (a is Map) return '${_q(jsonEncode(a))}::jsonb';
  throw StateError('Tipe tak dikenal untuk $key: $a');
}

String _insert(
  String table,
  List<Map<String, dynamic>> rowsA,
  List<Map<String, dynamic>> rowsB, {
  Set<String> drop = const {},
}) {
  final out = StringBuffer();
  for (var i = 0; i < rowsA.length; i++) {
    final a = rowsA[i];
    final b = rowsB[i];
    final keys = a.keys
        .where((k) => !drop.contains(k) && a[k] != null)
        .toList();
    out.writeln(
      'insert into public.$table (${keys.join(', ')}) values '
      '(${keys.map((k) => _value(k, a[k], b[k])).join(', ')});',
    );
  }
  return out.toString();
}

List<Map<String, dynamic>> _json<T>(
  Iterable<T> items,
  Map<String, dynamic> Function(T) f,
) => items.map(f).toList();

String buildSeedSql() {
  final a = _load(_genNowA);
  final b = _load(_genNowB);
  final o = StringBuffer()
    ..writeln(
      '-- =====================================================================',
    )
    ..writeln(
      '-- DIBANGKITKAN dari lib/data/dummy/seed_data.dart oleh `flutter test tool/gen_seed.dart`.',
    )
    ..writeln(
      '-- Jangan diedit manual. Akun demo: lihat docs/demo-accounts.md.',
    )
    ..writeln(
      '-- Waktu relatif terhadap saat seed dijalankan (supabase db reset).',
    )
    ..writeln(
      '-- =====================================================================',
    )
    ..writeln()
    ..writeln('create temp table seed_anchor as select')
    ..writeln(
      "  now() as n, (date_trunc('day', now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta') as d;",
    )
    ..writeln();

  // Akun: auth.users memicu trigger handle_new_user → profiles.
  o.writeln('-- Akun (kata sandi demo: ${SeedData.demoPassword})');
  for (final id in a.profiles.keys) {
    final p = a.profiles[id]!;
    final pb = b.profiles[id]!;
    final created = _ts(
      p.createdAt!.toIso8601String(),
      pb.createdAt!.toIso8601String(),
    );
    final meta = jsonEncode({
      'name': p.name,
      'role': p.role.name == 'partner' ? 'partner' : 'renter',
      'phone': p.phone,
      'campus': p.campus,
    });
    final app = p.role.name == 'admin'
        ? '{"provider":"email","providers":["email"],"role":"admin"}'
        : '{"provider":"email","providers":["email"]}';
    o.writeln(
      // GoTrue mencari user dengan instance_id nol dan membaca kolom token
      // sebagai string non-null; tanpa ini login gagal (invalid_credentials /
      // "Database error querying schema").
      'insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, '
      'confirmation_token, recovery_token, email_change, email_change_token_new, '
      'raw_app_meta_data, raw_user_meta_data, created_at, updated_at) values '
      "('00000000-0000-0000-0000-000000000000', ${_q(id)}, 'authenticated', 'authenticated', ${_q(p.email)}, "
      "extensions.crypt(${_q(SeedData.demoPassword)}, extensions.gen_salt('bf')), now(), "
      "'', '', '', '', "
      "${_q(app)}::jsonb, ${_q(meta)}::jsonb, $created, $created);",
    );
    o.writeln(
      'insert into auth.identities (user_id, provider_id, identity_data, provider, created_at, updated_at, last_sign_in_at) values '
      "(${_q(id)}, ${_q(id)}, ${_q(jsonEncode({'sub': id, 'email': p.email, 'email_verified': true}))}::jsonb, "
      "'email', now(), now(), now());",
    );
    final acc = p.payoutAccount;
    o.writeln(
      'update public.profiles set created_at = $created'
      '${p.partnerPosition != null ? ', partner_position = ${_q(p.partnerPosition!)}' : ''}'
      '${acc != null ? ', bank_name = ${_q(acc.bank)}, bank_account_number = ${_q(acc.accountNumber ?? '')}, bank_account_name = ${_q(acc.accountName)}' : ''}'
      ' where id = ${_q(id)};',
    );
  }
  o.writeln();

  o.writeln('-- Pengaturan pembayaran');
  final s = a.settings;
  o.writeln(
    'update public.payment_settings set '
    'qris_emv = ${s.qrisEmv == null ? 'null' : _q(s.qrisEmv!)}, '
    'merchant_name = ${s.merchantName == null ? 'null' : _q(s.merchantName!)}, '
    'nmid = ${s.nmid == null ? 'null' : _q(s.nmid!)}, '
    "disbursement_bank = ${_q(s.disbursementAccount!.bank)}, "
    "disbursement_account_name = ${_q(s.disbursementAccount!.accountName)};",
  );
  o.writeln();

  Map<String, dynamic> j(dynamic m) =>
      (m.toJson() as Map).cast<String, dynamic>();

  o.writeln('-- Organisasi');
  o.write(
    _insert(
      'organizations',
      _json(a.organizations.values, j),
      _json(b.organizations.values, j),
    ),
  );
  o.writeln('\n-- Tempat');
  const nested = {'rooms', 'menu', 'promos'};
  o.write(
    _insert(
      'venues',
      _json(a.venues.values, j),
      _json(b.venues.values, j),
      drop: nested,
    ),
  );
  o.write(
    _insert(
      'venue_contacts',
      _json(a.contacts.values, j),
      _json(b.contacts.values, j),
    ),
  );
  final roomsA = [for (final v in a.venues.values) ...v.rooms];
  final roomsB = [for (final v in b.venues.values) ...v.rooms];
  o.write(_insert('rooms', _json(roomsA, j), _json(roomsB, j)));
  o.write(
    _insert(
      'menu_items',
      _json([for (final v in a.venues.values) ...v.menu], j),
      _json([for (final v in b.venues.values) ...v.menu], j),
    ),
  );
  final promosA = [for (final v in a.venues.values) ...v.promos];
  final promosB = [for (final v in b.venues.values) ...v.promos];
  o.write(
    _insert('promos', _json(promosA, j), _json(promosB, j), drop: {'room_ids'}),
  );
  for (final p in promosA) {
    for (final r in p.roomIds) {
      o.writeln(
        'insert into public.promo_rooms (promo_id, room_id) values (${_q(p.id)}, ${_q(r)});',
      );
    }
  }
  o.writeln('\n-- Booking & uang');
  o.write(
    _insert(
      'bookings',
      _json(a.bookings.values, j),
      _json(b.bookings.values, j),
    ),
  );
  o.write(
    _insert(
      'payments',
      _json(a.payments.values, j),
      _json(b.payments.values, j),
    ),
  );
  o.write(
    _insert(
      'cancellations',
      _json(a.cancellations.values, j),
      _json(b.cancellations.values, j),
    ),
  );
  o.write(
    _insert('payouts', _json(a.payouts.values, j), _json(b.payouts.values, j)),
  );
  o.write(
    _insert(
      'reschedule_requests',
      _json(a.reschedules.values, j),
      _json(b.reschedules.values, j),
    ),
  );
  o.write(
    _insert(
      'disputes',
      _json(a.disputes.values, j),
      _json(b.disputes.values, j),
    ),
  );
  o.write(
    _insert(
      'ratings',
      _json(a.ratings.values, j),
      _json(b.ratings.values, j),
    ),
  );
  o.write(
    _insert(
      'partner_penalties',
      _json(a.penalties.values, j),
      _json(b.penalties.values, j),
    ),
  );
  o.writeln('\n-- Notifikasi');
  o.write(
    _insert(
      'notifications',
      _json(a.notifications.values, j),
      _json(b.notifications.values, j),
    ),
  );
  o.writeln();
  o.writeln('-- Kode booking berikutnya tidak bentrok dengan seed.');
  o.writeln("select setval('public.booking_code_seq', 600);");
  return o.toString();
}

/// Varian demo "QRIS belum tersedia": jalankan setelah `seed.sql`. Setara
/// `SeedData.load(withQris: false)` dan RPC `clear_qris`; rekening transfer
/// keluar tetap. Penyewa terblokir di checkout sampai admin memasang QRIS.
String buildNoQrisSeedSql() => '''
-- =====================================================================
-- DIBANGKITKAN oleh `flutter test tool/gen_seed.dart`. Jangan diedit manual.
-- Jalankan SETELAH seed.sql untuk mendemokan skenario "QRIS belum tersedia".
-- =====================================================================
update public.payment_settings set qris_emv = null, merchant_name = null, nmid = null;
''';
