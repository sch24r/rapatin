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
import 'package:rapatin/domain/account.dart';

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

/// Satu akun: auth.users (memicu profiles), identitas, lalu lengkapi profil.
void _writeAccount(StringBuffer o, Profile p, Profile pb, {bool baru = false}) {
  final id = p.id;
  // `baru`: akun dibuat saat seed jalan (produksi), bukan dijadwal mundur.
  final created = baru
      ? 'now()'
      : _ts(p.createdAt!.toIso8601String(), pb.createdAt!.toIso8601String());
  final meta = jsonEncode({
    'name': p.name,
    'role': p.role.name == 'partner' ? 'partner' : 'renter',
    'phone': p.phone,
    'campus': p.campus,
  });
  final isAdmin = p.role.name == 'admin';
  final app = isAdmin
      ? '{"provider":"email","providers":["email"],"role":"admin"}'
      : '{"provider":"email","providers":["email"]}';
  final pw = isAdmin ? 'admin_pw' : 'demo_pw';
  o.writeln(
    // GoTrue mencari user dengan instance_id nol dan membaca kolom token
    // sebagai string non-null; tanpa ini login gagal (invalid_credentials /
    // "Database error querying schema").
    'insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, '
    'confirmation_token, recovery_token, email_change, email_change_token_new, '
    'raw_app_meta_data, raw_user_meta_data, created_at, updated_at) values '
    "('00000000-0000-0000-0000-000000000000', ${_q(id)}, 'authenticated', 'authenticated', ${_q(p.email)}, "
    "extensions.crypt((select $pw from seed_cfg), extensions.gen_salt('bf')), now(), "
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

/// Prelude + badan seed. UUID deterministik di `SeedData` (untuk tes) diganti
/// UUID acak saat seed dijalankan, termasuk yang tertanam di path dan JSON.
String _wrap(String body) =>
    """
$_prelude
do \$seedrun\$
declare
  body text := \$seed\$
$body\$seed\$;
  r record;
begin
  -- `seed.random_ids=off` hanya untuk pgTAP (scripts/test_sql.sh), yang
  -- memakai UUID tetap lewat tests.id(); lainnya selalu acak.
  if coalesce(current_setting('seed.random_ids', true), 'on') <> 'off' then
    insert into seed_ids (old, new)
      select u, gen_random_uuid()::text from (
        select distinct m[1] as u
        from regexp_matches(body, '([0-9a-f]{8}-0000-4000-8000-[0-9a-f]{12})', 'g') as m
      ) d;
    for r in select old, new from seed_ids loop
      body := replace(body, r.old, r.new);
    end loop;
  end if;
  execute body;
end \$seedrun\$;
""";

const _prelude =
    """
-- Konfigurasi: kata sandi dari `select set_config('seed.admin_pw', ..., false)`
-- yang dijalankan sebelum berkas ini (scripts/reseed_remote.sh). Tanpa itu,
-- dipakai '${SeedData.demoPassword}' (hanya untuk lokal/CI).
create temp table seed_cfg as select
  coalesce(nullif(current_setting('seed.admin_pw', true), ''), '${SeedData.demoPassword}') as admin_pw,
  coalesce(nullif(current_setting('seed.demo_pw', true), ''), '${SeedData.demoPassword}') as demo_pw;
create temp table seed_ids (old text primary key, new text not null);
create temp table seed_anchor as select
  now() as n, (date_trunc('day', now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta') as d;
""";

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
    ..writeln();

  // Akun: auth.users memicu trigger handle_new_user → profiles.
  o.writeln('-- Akun (kata sandi dari seed_cfg; lihat prelude)');
  for (final id in a.profiles.keys) {
    _writeAccount(o, a.profiles[id]!, b.profiles[id]!);
  }
  o.writeln();

  o.writeln('-- Pengaturan pembayaran');
  final s = a.settings;
  // QRIS aktif = versi pertama; booking yang dibuat sesudahnya mengunci versi ini.
  final qrisVersi = s.qrisEmv == null
      ? ''
      : 'insert into public.qris_versions (qris_emv, merchant_name, nmid) values '
            '(${_q(s.qrisEmv!)}, ${s.merchantName == null ? 'null' : _q(s.merchantName!)}, '
            '${s.nmid == null ? 'null' : _q(s.nmid!)});\n';
  o.write(qrisVersi);
  o.writeln(
    'update public.payment_settings set '
    'qris_emv = ${s.qrisEmv == null ? 'null' : _q(s.qrisEmv!)}, '
    'merchant_name = ${s.merchantName == null ? 'null' : _q(s.merchantName!)}, '
    'nmid = ${s.nmid == null ? 'null' : _q(s.nmid!)}, '
    '${s.qrisEmv == null ? '' : 'qris_version_id = (select id from public.qris_versions order by created_at desc limit 1), '}'
    "disbursement_bank = ${_q(s.disbursementAccount!.bank)}, "
    "disbursement_account_name = ${_q(s.disbursementAccount!.accountName)} where id;",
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
      drop: {'qris_version_id'},
    ),
  );
  o.write(
    _insert(
      'payments',
      _json(a.payments.values, j),
      _json(b.payments.values, j),
      drop: {'qris_version_id'},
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
      drop: {'damages_qris_version_id'},
    ),
  );
  o.write(
    _insert(
      'renter_warnings',
      _json(a.renterWarnings.values, j),
      _json(b.renterWarnings.values, j),
    ),
  );
  o.write(
    _insert('ratings', _json(a.ratings.values, j), _json(b.ratings.values, j)),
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
  return _wrap(o.toString());
}

/// Varian demo "QRIS belum tersedia": jalankan setelah `seed.sql`. Setara
/// `SeedData.load(withQris: false)` dan RPC `clear_qris`; rekening transfer
/// keluar tetap. Penyewa terblokir di checkout sampai admin memasang QRIS.
String buildNoQrisSeedSql() => '''
-- =====================================================================
-- DIBANGKITKAN oleh `flutter test tool/gen_seed.dart`. Jangan diedit manual.
-- Jalankan SETELAH seed.sql untuk mendemokan skenario "QRIS belum tersedia".
-- =====================================================================
update public.payment_settings set qris_emv = null, merchant_name = null, nmid = null, qris_version_id = null where id;
''';

/// Seed minimal untuk produksi: hanya akun admin. Tidak ada tempat, booking,
/// QRIS, atau akun demo; semuanya dibuat lewat aplikasi oleh pengguna asli.
String buildMinimalSeedSql() {
  final a = _load(_genNowA);
  final b = _load(_genNowB);
  final admin = a.profiles.values.singleWhere((p) => p.role.name == 'admin');
  final o = StringBuffer()
    ..writeln('-- =====================================================')
    ..writeln(
      '-- DIBANGKITKAN oleh `flutter test tool/gen_seed.dart`. Jangan diedit.',
    )
    ..writeln('-- Seed minimal (produksi): hanya akun admin.')
    ..writeln(
      '-- Kata sandi: seed.admin_pw (wajib diisi oleh scripts/reseed_remote.sh).',
    )
    ..writeln('-- =====================================================');
  _writeAccount(o, admin, b.profiles[admin.id]!, baru: true);
  return _wrap(o.toString());
}
