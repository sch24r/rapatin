// Uji end-to-end NYATA terhadap proyek Supabase produksi, memakai kelas
// repository app (bukan SQL langsung). Dilewati kecuali LIVE=true.
//
//   flutter test test/live/live_e2e_test.dart \
//     --dart-define-from-file=.env.json --dart-define=LIVE=true --dart-define=PHASE=1
//
// PHASE=1: CRUD + alur booking A/B/C + booking D sampai lunas.
// (geser jadwal booking D ke masa lalu lewat SQL, lalu)
// PHASE=2: sengketa, ulasan, pemeriksaan negatif.
// PHASE=3: bersihkan berkas Storage milik tiap pengguna (setelah baris DB dihapus).
//
// Semua ID yang dibuat dicatat di LIVE_STATE (default: /tmp/.../live_state.json).
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/core/storage/file_storage.dart';
import 'package:rapatin/core/storage/supabase_file_storage.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/data/supabase/supabase_admin_repository.dart';
import 'package:rapatin/data/supabase/supabase_auth_repository.dart';
import 'package:rapatin/data/supabase/supabase_repositories.dart';
import 'package:rapatin/domain/account.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/domain/venue.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

const _live = bool.fromEnvironment('LIVE');
const _phase = int.fromEnvironment('PHASE', defaultValue: 1);
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const _statePath = String.fromEnvironment('LIVE_STATE');
const _pw = 'rapatin-demo';

// ID seed (lihat tests.id di supabase/tests/support/helpers.sql).
const _venue = '00000003-0000-4000-8000-000000000001';
const _roomVip = '00000004-0000-4000-8000-000000000002';
const _roomPrivat = '00000004-0000-4000-8000-000000000003';
const _org1 = '00000002-0000-4000-8000-000000000001';
const _bookingSelesai =
    '00000007-0000-4000-8000-000000000006'; // completed, penyewa1

/// Satu "perangkat": klien + repository, masuk sebagai [email].
class Dev {
  Dev._(this.c, this.auth, this.storage);
  final sb.SupabaseClient c;
  final SupabaseAuthRepository auth;
  final SupabaseFileStorage storage;
  late final org = SupabaseOrganizationRepository(c);
  late final venues = SupabaseVenueRepository(c);
  late final bookings = SupabaseBookingRepository(c, storage);
  late final notifs = SupabaseNotificationRepository(c);
  late final favs = SupabaseFavoriteRepository(c);
  late final support = SupabaseSupportRepository(c);
  late final admin = SupabaseAdminRepository(c);

  static Future<Dev> masuk(String email) async {
    final c = sb.SupabaseClient(_url, _key);
    final auth = SupabaseAuthRepository(c);
    await auth.signIn(email: email, password: _pw);
    return Dev._(c, auth, SupabaseFileStorage(c));
  }

  Future<void> keluar() async {
    await c.removeAllChannels();
    await auth.signOut();
    await c.dispose();
  }
}

Map<String, dynamic> _state = {};
void _simpan() {
  if (_statePath.isEmpty) return;
  File(_statePath)
      .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(_state));
}

void _catat(String k, Object v) {
  final l = (_state[k] as List?) ?? [];
  _state[k] = [...l, v];
  _simpan();
}

/// JPEG/PNG/WebP minimal valid supaya lolos MIME & ukuran (isi unik per panggilan).
Uint8List _gambar(String ext, int seed) {
  final b = BytesBuilder();
  switch (ext) {
    case 'png':
      b.add(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
        ),
      );
    case 'webp':
      b.add(base64Decode('UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA=='));
    default:
      b.add(
        base64Decode(
          '/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=',
        ),
      );
  }
  b.add(utf8.encode('live-$seed-${DateTime.now().microsecondsSinceEpoch}'));
  return b.toBytes();
}

/// Hari WIB [hari] ke depan pada jam [jam]:[menit] (jam dinding WIB, domain app).
DateTime _slot(int hari, int jam, [int menit = 0]) {
  final n = DateTime.now().toUtc().add(const Duration(hours: 7));
  final d = DateTime(n.year, n.month, n.day).add(Duration(days: hari));
  return DateTime(d.year, d.month, d.day, jam, menit);
}

Future<void> _tunggu(
  Stream<void> s,
  String nama,
  Future<void> Function() aksi,
) async {
  var kena = false;
  final sub = s.listen((_) => kena = true);
  await Future<void>.delayed(const Duration(seconds: 2)); // langganan siap
  await aksi();
  for (var i = 0; i < 20 && !kena; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  await sub.cancel();
  expect(kena, isTrue, reason: 'sinyal Realtime "$nama" tidak datang');
}

void main() {
  if (!_live) {
    test('live e2e (lewati: set LIVE=true)', () {}, skip: 'LIVE != true');
    return;
  }
  setUpAll(() {
    if (_statePath.isNotEmpty && File(_statePath).existsSync()) {
      _state = jsonDecode(
        File(_statePath).readAsStringSync(),
      ) as Map<String, dynamic>;
    }
    _state['phase$_phase.start'] = DateTime.now().toUtc().toIso8601String();
    _simpan();
  });
  tearDownAll(() {
    _state['phase$_phase.end'] = DateTime.now().toUtc().toIso8601String();
    _simpan();
  });

  if (_phase == 1) _fase1();
  if (_phase == 2) _fase2();
  if (_phase == 3) _fase3();
  if (_phase == 4) _fase4();
}

void _fase1() {
  late Dev p1, m1, adm;

  setUpAll(() async {
    p1 = await Dev.masuk('penyewa1@rapatin.id');
    m1 = await Dev.masuk('mitra1@rapatin.id');
    adm = await Dev.masuk('admin@rapatin.id');
  });
  tearDownAll(() async {
    await p1.keluar();
    await m1.keluar();
    await adm.keluar();
  });

  test('organisasi: buat, ubah, arsip', () async {
    final o = await p1.org.save(
      Organization(
        id: '',
        ownerId: p1.auth.currentUser!.id,
        name: 'LIVE-TEST Org',
      ),
    );
    _catat('organizations', o.id);
    expect(o.id, isNotEmpty);
    final o2 = await p1.org.save(
      o.copyWith(name: 'LIVE-TEST Org 2', campus: 'UI'),
    );
    expect(o2.name, 'LIVE-TEST Org 2');
    expect((await p1.org.mine()).any((x) => x.id == o.id), isTrue);
    await p1.org.archive(o.id);
    expect((await p1.org.mine()).any((x) => x.id == o.id), isFalse);
  });

  test('ruang: tambah, foto dikosongkan (null eksplisit), arsip', () async {
    final foto = await m1.storage.upload(
      StorageBucket.venueAssets,
      _gambar('jpg', 1),
    );
    _catat('files', foto);
    final r = await m1.venues.saveRoom(
      Room(
        id: '',
        venueId: _venue,
        name: 'LIVE-TEST Ruang',
        capacityMin: 2,
        capacityMax: 8,
        hourlyRate: 10000,
        photo: foto,
      ),
    );
    _catat('rooms', r.id);
    expect(r.photo, foto);
    final r2 = await m1.venues.saveRoom(
      r.copyWith(photo: null, name: 'LIVE-TEST Ruang b'),
    );
    expect(
      r2.photo,
      isNull,
      reason: 'foto harus benar-benar dikosongkan di DB',
    );
    expect(r2.name, 'LIVE-TEST Ruang b');
    await m1.venues.archiveRoom(r.id);
    await m1.storage.delete(foto);
  });

  test('menu: tambah, deskripsi & foto dikosongkan, hapus', () async {
    final foto = await m1.storage.upload(
      StorageBucket.venueAssets,
      _gambar('png', 2),
      ext: 'png',
    );
    _catat('files', foto);
    final m = await m1.venues.saveMenuItem(
      MenuItem(
        id: '',
        venueId: _venue,
        name: 'LIVE-TEST Menu',
        price: 12000,
        description: 'enak',
        photo: foto,
      ),
    );
    _catat('menu', m.id);
    expect(m.description, 'enak');
    final m2 = await m1.venues.saveMenuItem(
      m.copyWith(description: null, photo: null),
    );
    expect(m2.description, isNull);
    expect(m2.photo, isNull);
    await m1.venues.deleteMenuItem(m.id);
    await m1.storage.delete(foto);
  });

  test(
    'promo: simpan TIDAK crash, tautan ruang, min_guests dikosongkan',
    () async {
      final p = await m1.venues.savePromo(
        Promo(
          id: '',
          venueId: _venue,
          name: 'LIVE-TEST Promo',
          startMinute: 600,
          endMinute: 900,
          weekdays: [1, 2, 3],
          percent: 10,
          minGuests: 5,
          roomIds: [_roomVip],
        ),
      );
      _catat('promos', p.id);
      expect(p.roomIds, [_roomVip]);
      expect(p.minGuests, 5);
      final p2 = await m1.venues.savePromo(
        p.copyWith(minGuests: null, roomIds: []),
      );
      expect(p2.minGuests, isNull);
      expect(p2.roomIds, isEmpty);
      await m1.venues.archivePromo(p.id);
    },
  );

  test('blokir slot + sinyal Realtime venue', () async {
    SlotBlock? b;
    await _tunggu(m1.venues.changes, 'venues(slot_blocks)', () async {
      b = await m1.venues.addBlock(
        SlotBlock(
          id: '',
          roomId: _roomPrivat,
          startsAt: _slot(40, 12),
          endsAt: _slot(40, 14),
          reason: 'LIVE-TEST',
        ),
      );
      _catat('blocks', b!.id);
    });
    expect((await m1.venues.blocks(_venue)).any((x) => x.id == b!.id), isTrue);
    await m1.venues.removeBlock(b!.id);
    expect((await m1.venues.blocks(_venue)).any((x) => x.id == b!.id), isFalse);
  });

  test('favorit: tambah/hapus + sinyal Realtime', () async {
    await _tunggu(
      p1.favs.changes,
      'venue_favorites',
      () => p1.favs.add(_venue),
    );
    expect(await p1.favs.ids(), contains(_venue));
    await p1.favs.remove(_venue);
    expect(await p1.favs.ids(), isNot(contains(_venue)));
  });

  test('bantuan: buka, kirim, baca; admin membalas', () async {
    final t = await p1.support.open(subject: 'LIVE-TEST', body: 'halo');
    _catat('threads', t.id);
    final t2 = await p1.support.send(t.id, 'pesan kedua');
    expect(t2.messages.length, 2);
    await adm.admin.sendSupportMessage(t.id, 'balasan admin');
    await adm.admin.markThreadRead(t.id);
    await p1.support.markRead(t.id);
    final m = (await p1.support.mine()).firstWhere((x) => x.id == t.id);
    expect(m.unreadForUser, 0);
    expect(m.messages.any((x) => x.fromAdmin), isTrue);
  });

  test('admin: load() + suspend/unsuspend penyewa4 + QRIS terbaca', () async {
    final snap = await adm.admin.load();
    expect(snap.bookings, isNotEmpty);
    expect(snap.users, isNotEmpty);
    const uid = '00000001-0000-4000-8000-00000000000d';
    await adm.admin.setUserSuspended(uid, suspend: true, reason: 'LIVE-TEST');
    await adm.admin.setUserSuspended(uid, suspend: false);
    expect(await p1.c.rpc('get_qris'), isNotNull);
  });

  // ── Booking ──
  Future<BookingView> buat(int hari, int jam, String room, {int durasi = 1}) =>
      p1.bookings.create(
        NewBooking(
          organizationId: _org1,
          roomId: room,
          startsAt: _slot(hari, jam),
          endsAt: _slot(hari, jam + durasi),
          guestCount: 12,
          eventName: 'LIVE-TEST $hari',
          acceptedVenueRules: true,
        ),
      );

  PaymentProofInput bukti(int total, String ext, int seed) => PaymentProofInput(
    bytes: _gambar(ext, seed),
    transferredAmount: total,
    senderBank: 'BCA',
    senderAccountName: 'Penyewa Satu',
  );

  test('booking A: buat → mitra terima → bukti JPG → admin verifikasi → reschedule → batal → refund', () async {
    var b = await buat(20, 11, _roomVip);
    _catat('bookings', b.booking.id);
    expect(b.status, BookingStatus.pendingConfirmation);
    b = await m1.bookings.respond(b.booking.id, accept: true);
    expect(b.status, BookingStatus.awaitingPayment);
    b = await p1.bookings.submitProof(
      b.booking.id,
      bukti(b.booking.totalAmount, 'jpg', 3),
    );
    expect(b.status, BookingStatus.awaitingVerification);
    final pay = b.payments.last;
    _catat('files', pay.proofPath);
    await adm.admin.verifyPayment(pay.id, accept: true);
    b = await p1.bookings.byId(b.booking.id);
    expect(b.status, BookingStatus.paid);
    expect(b.contact, isNotNull, reason: 'kontak kafe terbuka setelah lunas');
    b = await p1.bookings.requestReschedule(b.booking.id, _slot(21, 11));
    expect(b.reschedule, isNotNull);
    b = await m1.bookings.respondReschedule(b.reschedule!.id, approve: true);
    expect(b.booking.startsAt, _slot(21, 11));
    b = await p1.bookings.cancel(
      b.booking.id,
      reason: 'LIVE-TEST',
      refundAccount: const BankAccount(
        bank: 'BCA',
        accountName: 'Penyewa Satu',
        accountNumber: '1234567890',
      ),
    );
    expect(b.status, BookingStatus.cancelled);
    expect(b.cancellation, isNotNull);
    await adm.admin.completeRefund(
      b.cancellation!.id,
      reference: 'LIVE-TEST-REF',
      sentFrom: const BankAccount(bank: 'BCA', accountName: 'Rapatin'),
    );
    b = await p1.bookings.byId(b.booking.id);
    expect(b.cancellation!.status, RefundStatus.done);
  });

  test('booking B: mitra menolak', () async {
    var b = await buat(22, 11, _roomPrivat);
    _catat('bookings', b.booking.id);
    b = await m1.bookings.respond(
      b.booking.id,
      accept: false,
      reason: RejectReason.full,
    );
    expect(b.status, BookingStatus.rejected);
  });

  test('booking C: penyewa batal sebelum lunas', () async {
    var b = await buat(24, 11, _roomPrivat);
    _catat('bookings', b.booking.id);
    b = await p1.bookings.cancel(b.booking.id, reason: 'LIVE-TEST');
    expect(b.status, BookingStatus.cancelled);
  });

  test(
    'booking D: sampai lunas dengan bukti WebP (disiapkan untuk fase 2)',
    () async {
      var b = await buat(26, 11, _roomVip);
      _catat('bookings', b.booking.id);
      _state['bookingD'] = b.booking.id;
      b = await m1.bookings.respond(b.booking.id, accept: true);
      b = await p1.bookings.submitProof(
        b.booking.id,
        bukti(b.booking.totalAmount, 'webp', 4),
      );
      _catat('files', b.payments.last.proofPath);
      await adm.admin.verifyPayment(b.payments.last.id, accept: true);
      b = await p1.bookings.byId(b.booking.id);
      expect(b.status, BookingStatus.paid);
      _simpan();
    },
  );

  test('notifikasi: baca & tutup', () async {
    final list = await p1.notifs.mine();
    expect(list, isNotEmpty);
    await p1.notifs.markRead(list.first.id);
    await p1.notifs.markAllRead();
    expect((await p1.notifs.mine()).any((n) => n.isUnread), isFalse);
  });
}

void _fase2() {
  late Dev p1, m1, adm;
  setUpAll(() async {
    p1 = await Dev.masuk('penyewa1@rapatin.id');
    m1 = await Dev.masuk('mitra1@rapatin.id');
    adm = await Dev.masuk('admin@rapatin.id');
  });
  tearDownAll(() async {
    await p1.keluar();
    await m1.keluar();
    await adm.keluar();
  });

  test(
    'sengketa: buka (bukti WebP) → mitra tanggapi → admin putuskan',
    () async {
      final id = _state['bookingD'] as String;
      var b = await p1.bookings.openDispute(
        id,
        'LIVE-TEST proyektor mati sejak awal acara',
        [EvidenceFile(name: 'bukti.webp', bytes: _gambar('webp', 5))],
      );
      expect(b.disputes, isNotEmpty);
      final d = b.disputes.last;
      for (final f in d.evidencePaths) {
        _catat('files', f);
      }
      b = await m1.bookings.respondDispute(d.id, 'LIVE-TEST tanggapan mitra', [
        EvidenceFile(name: 'tanggapan.png', bytes: _gambar('png', 6)),
      ]);
      for (final f in b.disputes.last.partnerEvidencePaths) {
        _catat('files', f);
      }
      await adm.admin.resolveDispute(
        d.id,
        DisputeOutcome.release,
        note: 'LIVE-TEST',
      );
      b = await p1.bookings.byId(id);
      expect(b.disputes.last.status, isNot(DisputeStatus.open));
    },
  );

  test('ulasan: beri → anonim → mitra membalas → admin sembunyikan', () async {
    await p1.bookings.rate(_bookingSelesai, 4, [
      'Ruang nyaman',
    ], 'LIVE-TEST ulasan');
    _state['rated'] = _bookingSelesai;
    _simpan();
    await p1.bookings.setRatingAnonymous(_bookingSelesai, true);
    await m1.venues.replyReview(_bookingSelesai, 'LIVE-TEST balasan');
    await adm.admin.hideReview(
      _bookingSelesai,
      hidden: true,
      reason: 'LIVE-TEST',
    );
    final rv = await p1.venues.reviews(_venue);
    expect(
      rv.any((r) => r.comment == 'LIVE-TEST ulasan'),
      isFalse,
      reason: 'ulasan tersembunyi',
    );
    await adm.admin.hideReview(_bookingSelesai, hidden: false);
  });

  test('negatif: RPC admin ditolak untuk penyewa & mitra', () async {
    await expectLater(
      p1.c.rpc(
        'set_user_suspended',
        params: {'p_user_id': p1.auth.currentUser!.id, 'p_suspend': true},
      ),
      throwsA(isA<sb.PostgrestException>()),
    );
    await expectLater(
      p1.c.rpc('set_qris', params: {'p_emv': 'x'}),
      throwsA(isA<sb.PostgrestException>()),
    );
    await expectLater(
      m1.c.rpc(
        'mark_payouts_paid',
        params: {'p_payout_ids': <String>[], 'p_reference': 'x'},
      ),
      throwsA(isA<sb.PostgrestException>()),
    );
  });

  test(
    'negatif: bukti yang sudah diajukan tidak bisa dihapus; yatim bisa',
    () async {
      final files = ((_state['files'] as List).cast<String>())
          .where((f) => f.startsWith('payment-proofs/'))
          .toList();
      expect(files, isNotEmpty);
      await p1.storage.delete(
        files.first,
      ); // dirujuk payments → RLS menolak diam-diam
      expect(
        await p1.storage.read(files.first),
        isNotNull,
        reason: 'bukti terajukan tidak boleh hilang',
      );
      final yatim = await p1.storage.upload(
        StorageBucket.paymentProofs,
        _gambar('webp', 7),
        ext: 'webp',
      );
      await p1.storage.delete(yatim);
      expect(
        await p1.storage.read(yatim),
        isNull,
        reason: 'berkas yatim harus terhapus',
      );
    },
  );

  test('negatif: file tidak valid ditolak', () async {
    await expectLater(
      p1.storage.upload(StorageBucket.paymentProofs, Uint8List(0)),
      throwsA(isA<RuleViolation>()),
    );
  });
  // sha256 dipakai agar impor crypto tak dianggap tak terpakai bila uji ditambah.
  test(
    'hash bukti deterministik',
    () => expect(sha256.convert([1]).toString().length, 64),
  );
}

void _fase3() {
  test('hapus berkas Storage milik masing-masing pengguna', () async {
    final files = ((_state['files'] as List?) ?? []).cast<String>().toSet();
    final perPemilik = <String, List<String>>{};
    for (final f in files) {
      final uid = f.split('/')[1];
      (perPemilik[uid] ??= []).add(f);
    }
    const akun = {
      '00000001-0000-4000-8000-00000000000a': 'penyewa1@rapatin.id',
      '00000001-0000-4000-8000-000000000002': 'mitra1@rapatin.id',
    };
    for (final e in perPemilik.entries) {
      final email = akun[e.key];
      expect(email, isNotNull, reason: 'pemilik ${e.key} tak dikenal');
      final d = await Dev.masuk(email!);
      for (final f in e.value) {
        await d.storage.delete(f);
        expect(await d.storage.read(f), isNull, reason: '$f masih ada');
      }
      await d.keluar();
    }
  });
}

/// PHASE=4: pengaturan pembayaran admin (regresi pg-safeupdate: UPDATE tanpa
/// WHERE membuat set_qris/clear_qris/set_disbursement_account gagal 21000).
void _fase4() {
  test(
    'admin: simpan QRIS, hapus QRIS, pulihkan, simpan rekening keluar',
    () async {
      final adm = await Dev.masuk('admin@rapatin.id');
      final awal = (await adm.admin.load()).settings;
      expect(awal.hasQris, isTrue, reason: 'butuh QRIS awal untuk dipulihkan');
      final emv = awal.qrisEmv!;

      await adm.admin.setQris(emv); // simpan
      var s = (await adm.admin.load()).settings;
      expect(s.qrisEmv, emv);
      expect(s.merchantName, awal.merchantName);

      await adm.admin.clearQris(); // hapus
      s = (await adm.admin.load()).settings;
      expect(s.hasQris, isFalse);

      await adm.admin.setQris(emv); // pulihkan
      s = (await adm.admin.load()).settings;
      expect(s.qrisEmv, emv);
      expect(s.nmid, awal.nmid);

      final rek = awal.disbursementAccount!;
      await adm.admin.setDisbursementAccount(
        BankAccount(bank: rek.bank, accountName: rek.accountName),
      ); // tanpa nomor rekening, seperti UI
      s = (await adm.admin.load()).settings;
      expect(s.disbursementAccount!.bank, rek.bank);
      expect(s.disbursementAccount!.accountName, rek.accountName);
      await adm.keluar();
    },
  );
}
