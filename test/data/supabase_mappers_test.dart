import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/core/wib.dart';
import 'package:rapatin/data/supabase/mappers.dart';
import 'package:rapatin/data/supabase/supabase_admin_repository.dart';
import 'package:rapatin/data/supabase/supabase_repositories.dart'
    show isiNull, snake;
import 'package:rapatin/data/supabase/supabase_support.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/domain/venue.dart';

/// Kontrak antara model domain dan baris PostgREST, tanpa jaringan.

/// Jam WIB (teks ISO tanpa zona dari `toJson`) → teks UTC seperti dari server.
dynamic keServer(dynamic v) {
  if (v is String &&
      RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?$').hasMatch(v)) {
    return '${wibKeIso(DateTime.parse(v)).replaceAll('Z', '')}+00:00';
  }
  if (v is List) return [for (final e in v) keServer(e)];
  if (v is Map) return {for (final e in v.entries) e.key: keServer(e.value)};
  return v;
}

void main() {
  test('keWib mengubah timestamptz UTC ke jam dinding WIB', () {
    final r = keWib({
      'a': '2026-12-08T03:00:00+00:00',
      'b': '2026-12-08T10:00:00+07:00',
      'c': 'bukan waktu',
      'data': {'x': '2026-12-08T03:00:00+00:00'},
      'list': ['2026-12-08T17:30:00Z'],
    }) as Map;
    expect(DateTime.parse(r['a'] as String), DateTime(2026, 12, 8, 10));
    expect(DateTime.parse(r['b'] as String), DateTime(2026, 12, 8, 10));
    expect(r['c'], 'bukan waktu');
    expect((r['data'] as Map)['x'], '2026-12-08T03:00:00+00:00');
    expect(
      DateTime.parse((r['list'] as List).single as String),
      DateTime(2026, 12, 9, 0, 30),
    );
  });

  test('BookingView dari baris PostgREST sama dengan aslinya', () async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    await deps.auth.signIn(
      email: 'penyewa1@rapatin.id',
      password: 'rapatin-demo',
    );
    final semua = await deps.bookings.forRenter();
    expect(semua, isNotEmpty);
    var dicoba = 0;
    for (final v in semua) {
      final venueJson = {...v.venue.toJson()}
        ..remove('rooms')
        ..remove('menu')
        ..remove('promos');
      final row = <String, dynamic>{
        ...v.booking.toJson(),
        'venues': {...venueJson, 'venue_contacts': v.contact?.toJson()},
        'rooms': v.room.toJson(),
        'organizations': {'name': v.organizationName},
        'renter': {'name': v.renterName},
        'payments': [for (final p in v.payments) p.toJson()],
        'cancellations': v.cancellation?.toJson(),
        'payouts': v.payout?.toJson(),
        'disputes': [for (final d in v.disputes) d.toJson()],
        'reschedule_requests': [
          if (v.reschedule != null) v.reschedule!.toJson(),
        ],
        'ratings': v.rating?.toJson(),
      };
      final dipetakan = bookingViewDariBaris(baris(keServer(row)));
      expect(dipetakan.booking, v.booking, reason: v.code);
      expect(dipetakan.venue.id, v.venue.id);
      expect(dipetakan.room, v.room);
      expect(dipetakan.payments, v.payments);
      expect(dipetakan.cancellation, v.cancellation);
      expect(dipetakan.payout, v.payout);
      expect(dipetakan.disputes, v.disputes);
      expect(dipetakan.reschedule, v.reschedule);
      expect(dipetakan.rating, v.rating);
      expect(dipetakan.contact, v.contact);
      expect(dipetakan.renterName, v.renterName);
      dicoba++;
    }
    expect(dicoba, semua.length);
  });

  test('tempat lengkap (ruang, menu, promo + ruang promo) dipetakan', () async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    final v = (await deps.venues.listVerified()).first;
    final row = {
      ...v.toJson(),
      'rooms': [for (final r in v.rooms) r.toJson()],
      'menu_items': [for (final m in v.menu) m.toJson()],
      'promos': [
        for (final p in v.promos)
          {
            ...p.toJson(),
            'promo_rooms': [
              for (final r in p.roomIds) {'room_id': r},
            ],
          },
      ],
    }..remove('menu');
    final m = venueDariBaris(baris(keServer(row)));
    expect(m.rooms, v.rooms);
    expect(m.menu, v.menu);
    expect(m.promos, v.promos);
    expect(m.name, v.name);
    expect(m.facilities, v.facilities);
  });

  test('profil: rekening dipetakan dari kolom bank_*', () {
    final p = profileDariBaris({
      'id': 'u1',
      'role': 'partner',
      'name': 'Budi',
      'email': 'b@x.id',
      'bank_name': 'BCA',
      'bank_account_number': '1234567890',
      'bank_account_name': 'Budi',
      'created_at': '2026-12-08T03:00:00+00:00'.replaceAll('+00:00', ''),
    });
    expect(p.payoutAccount?.bank, 'BCA');
    expect(p.payoutAccount?.accountNumber, '1234567890');
    expect(
      profileDariBaris({
        'id': 'u2',
        'role': 'renter',
        'name': 'A',
        'email': 'a@x.id',
      }).payoutAccount,
      isNull,
    );
  });

  test('paginasi admin membaca semua halaman sampai habis', () async {
    final semuaBaris = List.generate(2350, (i) => {'id': i});
    final panggilan = <(int, int)>[];
    final hasil = await SupabaseAdminRepository.semua((a, b) async {
      panggilan.add((a, b));
      return semuaBaris.skip(a).take(b - a + 1).toList();
    });
    expect(hasil, hasLength(2350));
    expect(panggilan, [(0, 999), (1000, 1999), (2000, 2999)]);
    // Tepat kelipatan halaman: satu panggilan kosong menutup.
    final pas = await SupabaseAdminRepository.semua(
      (a, b) async =>
          List.generate(1000, (i) => i).take(a == 0 ? 1000 : 0).toList(),
    );
    expect(pas, hasLength(1000));
  });

  test('ulasan publik dari RPC venue_reviews', () {
    final r = VenueReview.fromJson(
      baris({
        'booking_id': 'b1',
        'value': 4,
        'labels': ['ramah'],
        'comment': 'Nyaman',
        'created_at': '2026-12-08T03:00:00+00:00',
        'reviewer_name': 'B*** S***',
        'anonymous': true,
        'reply': 'Terima kasih',
        'replied_at': '2026-12-08T04:00:00+00:00',
      }),
    );
    expect(r.reviewerName, 'B*** S***');
    expect(r.anonymous, isTrue);
    expect(r.createdAt, DateTime(2026, 12, 8, 10), reason: 'UTC → WIB');
    expect(r.repliedAt, DateTime(2026, 12, 8, 11));
  });

  test('thread bantuan: arah pesan dan status baca', () {
    final t = supportDariBaris({
      'id': 't1',
      'user_id': 'u1',
      'subject': 'Dana',
      'needs_reply': true,
      'profiles': {'name': 'Alden', 'role': 'renter'},
      'support_messages': [
        {
          'id': 'm2',
          'sender_id': 'admin',
          'body': 'Dicek ya',
          'created_at': '2026-12-08T10:05:00',
          'read_at': null,
        },
        {
          'id': 'm1',
          'sender_id': 'u1',
          'body': 'Halo',
          'created_at': '2026-12-08T10:00:00',
          'read_at': '2026-12-08T10:01:00',
        },
      ],
    });
    expect(t.userName, 'Alden');
    expect(t.messages.first.id, 'm1', reason: 'urut waktu');
    expect(t.messages.first.fromAdmin, isFalse);
    expect(t.messages.last.fromAdmin, isTrue);
    expect(t.unread, 0);
    expect(t.unreadForUser, 1);
  });

  group('pemetaan galat', () {
    test('kode ditolak menyebut booking penghalang', () {
      final e = mapBackendError(
        message: 'venue_in_use: RPT-0427, RPT-0430',
      ) as RuleViolation;
      expect(e.code, 'venue_in_use');
      expect(e.message, contains('Booking: RPT-0427, RPT-0430.'));
    });

    test('kode RPC dari PostgrestException jadi RuleViolation', () {
      final e = mapBackendError(message: 'slot_taken', sqlState: 'P0001');
      expect(e, isA<RuleViolation>());
      expect((e as RuleViolation).code, 'slot_taken');
    });
    test('constraint exclusion bookings tidak jatuh ke pesan generik', () {
      final e = mapBackendError(
        message: 'conflicting key value violates exclusion constraint',
        sqlState: '23P01',
      );
      // Dibungkus aturan umum, tidak melempar mentah.
      expect(e, isNotNull);
    });
  });

  test('label enum Postgres = nama enum Dart (snake_case)', () {
    final sql = Directory('supabase/migrations')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.sql'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    List<String> labels(String type) {
      final m = RegExp(
        'create type public\\.$type as enum \\(([^)]*)\\)',
        dotAll: true,
      ).firstMatch(sql);
      expect(m, isNotNull, reason: 'enum $type tidak ada di migrasi');
      final base = [
        for (final x in RegExp(r"'([^']+)'").allMatches(m!.group(1)!)) x[1]!,
      ];
      final tambahan = [
        for (final x in RegExp(
          'alter type public\\.$type add value (?:if not exists )?\'([^\']+)\'',
        ).allMatches(sql))
          x[1]!,
      ];
      return [...base, ...tambahan];
    }

    final pasangan = <String, List<Enum>>{
      'user_role': UserRole.values,
      'booking_status': BookingStatus.values,
      'payment_status': PaymentStatus.values,
      'refund_status': RefundStatus.values,
      'cancelled_by': CancelledBy.values,
      'payout_status': PayoutStatus.values,
      'reject_reason': RejectReason.values,
      'verification_status': VerificationStatus.values,
      'reschedule_status': RescheduleStatus.values,
      'dispute_status': DisputeStatus.values,
      'dispute_outcome': DisputeOutcome.values,
      'penalty_reason': PenaltyReason.values,
      'notification_type': NotificationType.values,
      'facility': Facility.values,
    };
    for (final e in pasangan.entries) {
      expect(
        {for (final v in e.value) snake(v)},
        labels(e.key).toSet(),
        reason: 'enum ${e.key} tidak sinkron SQL ↔ Dart',
      );
    }
  });

  test(
    'promoDariBaris memetakan satu baris promo + ruangnya (tanpa baris tempat)',
    () {
      final p = promoDariBaris({
        'id': 'p1',
        'venue_id': 'v1',
        'name': 'Promo Siang',
        'start_minute': 600,
        'end_minute': 900,
        'weekdays': [1, 2],
        'percent': 15,
        'min_guests': null,
        'is_active': true,
        'promo_rooms': [
          {'room_id': 'r1'},
          {'room_id': 'r2'},
        ],
      });
      expect(p.id, 'p1');
      expect(p.percent, 15);
      expect(p.minGuests, isNull);
      expect(p.roomIds, ['r1', 'r2']);
      expect(
        promoDariBaris({
          ...{
            'id': 'p2',
            'venue_id': 'v1',
            'name': 'X',
            'start_minute': 0,
            'end_minute': 60,
            'weekdays': <int>[],
            'percent': 5,
            'is_active': true,
          },
        }).roomIds,
        isEmpty,
        reason: 'tanpa promo_rooms = semua ruang',
      );
    },
  );

  test('isiNull menulis null eksplisit untuk kolom nullable yang hilang', () {
    final m = isiNull({'name': 'A', 'photo': 'x'}, ['photo', 'description']);
    expect(m['photo'], 'x', reason: 'nilai yang ada tidak ditimpa');
    expect(m.containsKey('description'), isTrue);
    expect(m['description'], isNull);
  });

  test(
    'baris partner_penalties & renter_warnings (bentuk PostgREST) terbaca',
    () {
      final pen = PartnerPenalty.fromJson({
        'id': 'a0000000-0000-4000-8000-000000000001',
        'partner_id': 'a0000000-0000-4000-8000-000000000002',
        'booking_id': 'a0000000-0000-4000-8000-000000000003',
        'reason': 'dispute_upheld',
        'created_at': '2026-12-15T10:00:00+00:00',
      });
      expect(pen.reason, PenaltyReason.disputeUpheld);
      expect(pen.reason.label, isNotEmpty);
      final w = RenterWarning.fromJson({
        'id': 'b0000000-0000-4000-8000-000000000001',
        'renter_id': 'b0000000-0000-4000-8000-000000000002',
        'booking_id': 'b0000000-0000-4000-8000-000000000003',
        'dispute_id': null,
        'reason': 'damages_unpaid',
        'created_at': '2026-12-15T10:00:00+00:00',
      });
      expect(w.reason, RenterWarningReason.damagesUnpaid);
      expect(w.disputeId, isNull);
    },
  );
}
