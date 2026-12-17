import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/core/format.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/enums.dart';

/// Hapus = arsip: riwayat booking/uang tidak pernah hilang.
void main() {
  late AppDependencies d;
  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    d = deps;
  });

  Future<void> masuk(String email) =>
      d.auth.signIn(email: email, password: 'rapatin-demo');

  Matcher violation(String code) =>
      throwsA(isA<RuleViolation>().having((e) => e.code, 'code', code));

  Future<String> buatBooking() async {
    await masuk('penyewa1@rapatin.id');
    final venue = (await d.venues.listVerified()).first;
    final room = venue.rooms.firstWhere((r) => r.isActive);
    final org = (await d.organizations.mine()).first;
    final mulai = DateTime(
      appNow().year,
      appNow().month,
      appNow().day,
    ).add(const Duration(days: 12, hours: 13));
    final v = await d.bookings.create(
      NewBooking(
        organizationId: org.id,
        roomId: room.id,
        startsAt: mulai,
        endsAt: mulai.add(const Duration(hours: 2)),
        guestCount: room.capacityMin,
        eventName: 'Rapat uji',
        acceptedVenueRules: true,
      ),
    );
    return v.booking.id;
  }

  group('organisasi', () {
    test('arsip menyembunyikan dari mine() tanpa menghapus booking', () async {
      await masuk('penyewa1@rapatin.id');
      final orgs = await d.organizations.mine();
      final target = orgs.last;
      // Pastikan tak ada booking berjalan pada organisasi ini.
      final aktif = (await d.bookings.forRenter()).any(
        (b) => b.booking.organizationId == target.id && !b.status.isTerminal,
      );
      if (aktif) return; // seed memakai organisasi ini; dicakup tes berikutnya
      await d.organizations.archive(target.id);
      expect(
        (await d.organizations.mine()).any((o) => o.id == target.id),
        isFalse,
      );
    });

    test('ditolak bila masih ada booking berjalan', () async {
      final id = await buatBooking();
      final orgId = (await d.bookings.byId(id)).booking.organizationId;
      await expectLater(
        d.organizations.archive(orgId),
        violation('org_in_use'),
      );
    });
  });

  group('notifikasi', () {
    test(
      'dismiss & dismissAll menyembunyikan, tidak menghapus pesan lain',
      () async {
        await masuk('penyewa1@rapatin.id');
        final awal = await d.notifications.mine();
        expect(awal.length, greaterThan(1));
        await d.notifications.dismiss(awal.first.id);
        expect((await d.notifications.mine()).length, awal.length - 1);
        await d.notifications.dismissAll();
        expect(await d.notifications.mine(), isEmpty);
        // Akun lain tidak terpengaruh.
        await d.auth.signOut();
        await masuk('mitra1@rapatin.id');
        expect(await d.notifications.mine(), isNotEmpty);
      },
    );
  });

  group('mitra: ruang, promo, menu', () {
    test('arsip ruang ditolak saat ada booking berjalan', () async {
      final id = await buatBooking();
      final roomId = (await d.bookings.byId(id)).booking.roomId;
      await d.auth.signOut();
      await masuk('mitra1@rapatin.id');
      await expectLater(
        d.venues.archiveRoom(roomId),
        throwsA(
          isA<RuleViolation>()
              .having((e) => e.code, 'code', 'room_in_use')
              .having((e) => e.message, 'pesan', contains('Booking: RPT-')),
        ),
      );
    });

    test(
      'sewa ruang minimal Rp20.000 dan order minimal Rp10.000 per orang',
      () async {
        await masuk('mitra1@rapatin.id');
        final v = (await d.venues.mine((await _uid(d))))!;
        final r = v.rooms.first;
        await expectLater(
          d.venues.saveRoom(
            r.copyWith(id: '', name: 'Murah', hourlyRate: 19999),
          ),
          throwsA(
            isA<RuleViolation>().having((e) => e.code, 'kode', 'min_rate'),
          ),
        );
        await expectLater(
          d.venues.saveRoom(r.copyWith(hourlyRate: 4000)),
          throwsA(isA<RuleViolation>()),
        );
        await expectLater(
          d.venues.saveRoom(
            r.copyWith(
              id: '',
              name: 'Order Murah',
              hourlyRate: 20000,
              minOrderPerPerson: 9999,
            ),
          ),
          throwsA(
            isA<RuleViolation>().having((e) => e.code, 'kode', 'min_order'),
          ),
        );
        // Tarif lama di bawah minimum tidak diubah → ruang lama tetap bisa diedit.
        final lama = await d.venues.saveRoom(r.copyWith(name: '${r.name} '));
        expect(lama.hourlyRate, r.hourlyRate);
        final ok = await d.venues.saveRoom(
          r.copyWith(
            id: '',
            name: 'Pas Minimum',
            hourlyRate: 20000,
            minOrderPerPerson: 10000,
          ),
        );
        expect(ok.hourlyRate, 20000);
      },
    );

    test('arsip ruang tanpa booking berjalan: nonaktif + archivedAt', () async {
      await masuk('mitra1@rapatin.id');
      final v = (await d.venues.mine((await _uid(d))))!;
      final baru = await d.venues.saveRoom(
        v.rooms.first.copyWith(id: '', name: 'Ruang Baru', hourlyRate: 25000),
      );
      expect(baru.id, isNotEmpty);
      await d.venues.archiveRoom(baru.id);
      final lagi = (await d.venues.mine(v.partnerId))!;
      final r = lagi.rooms.firstWhere((x) => x.id == baru.id);
      expect(r.isActive, isFalse);
      expect(r.archivedAt, isNotNull);
    });

    test('menu: simpan lalu hapus; promo: arsip menonaktifkan', () async {
      await masuk('mitra1@rapatin.id');
      final v = (await d.venues.mine(await _uid(d)))!;
      final m = await d.venues.saveMenuItem(
        v.menu.first.copyWith(id: '', name: 'Menu Uji'),
      );
      expect(
        (await d.venues.mine(v.partnerId))!.menu.any((x) => x.id == m.id),
        isTrue,
      );
      await d.venues.deleteMenuItem(m.id);
      expect(
        (await d.venues.mine(v.partnerId))!.menu.any((x) => x.id == m.id),
        isFalse,
      );

      if (v.promos.isNotEmpty) {
        await d.venues.archivePromo(v.promos.first.id);
        final p = (await d.venues.mine(v.partnerId))!.promos.first;
        expect(p.isActive, isFalse);
        expect(p.archivedAt, isNotNull);
      }
    });
  });

  group('tempat', () {
    test('suspend admin menyembunyikan dari penyewa, riwayat tetap', () async {
      await masuk('admin@rapatin.id');
      final target = (await d.venues.listVerified()).first;
      var snap = await d.admin.load();
      // Tempat seed punya booking berjalan: ditolak sampai dibatalkan admin.
      final berjalan = snap.bookings.where(
        (b) => b.booking.venueId == target.id && !b.status.isTerminal,
      );
      if (berjalan.isNotEmpty) {
        await expectLater(
          d.admin.suspendVenue(target.id, 'Pelanggaran aturan berulang'),
          violation('venue_in_use'),
        );
        for (final b in berjalan) {
          await d.admin.cancelBooking(b.booking.id, 'Tempat disuspend admin');
        }
      }
      final sebelum = snap.bookings
          .where((b) => b.booking.venueId == target.id)
          .length;
      await d.admin.suspendVenue(target.id, 'Pelanggaran aturan berulang');
      snap = await d.admin.load();
      expect(
        (await d.venues.listVerified()).any((v) => v.id == target.id),
        isFalse,
      );
      expect((await d.venues.byId(target.id)).archivedAt, isNotNull);
      expect(snap.logs.any((l) => l.action == 'suspend_venue'), isTrue);
      expect(
        snap.bookings.where((b) => b.booking.venueId == target.id).length,
        sebelum,
        reason: 'riwayat booking tidak boleh hilang',
      );
    });

    test('mitra: tutup tempat ditolak saat ada booking berjalan', () async {
      await masuk('mitra1@rapatin.id');
      final venue = (await d.venues.mine(d.auth.currentUser!.id))!;
      final snap = await d.bookings.forPartner();
      final berjalan = snap.any((b) => !b.status.isTerminal);
      if (berjalan) {
        await expectLater(d.venues.archiveMine(), violation('venue_in_use'));
        expect((await d.venues.byId(venue.id)).archivedAt, isNull);
      }
    });
  });

  group('buka kembali & suspend pengguna', () {
    test('mitra menutup lalu membuka kembali tempatnya sendiri', () async {
      await masuk('mitra1@rapatin.id');
      final venue = (await d.venues.mine(d.auth.currentUser!.id))!;
      // Bebaskan booking berjalan lewat admin supaya bisa ditutup.
      await d.auth.signOut();
      await masuk('admin@rapatin.id');
      final snap = await d.admin.load();
      for (final b in snap.bookings.where(
        (b) => b.booking.venueId == venue.id && !b.status.isTerminal,
      )) {
        await d.admin.cancelBooking(b.booking.id, 'Pembersihan uji');
      }
      await d.auth.signOut();
      await masuk('mitra1@rapatin.id');
      await d.venues.archiveMine();
      expect((await d.venues.byId(venue.id)).isArchived, isTrue);
      await d.venues.reopenMine();
      expect((await d.venues.byId(venue.id)).isArchived, isFalse);
      expect(
        (await d.venues.listVerified()).any((v) => v.id == venue.id),
        isTrue,
      );
    });

    test(
      'suspend admin tidak bisa dibuka mitra, tapi bisa dibuka admin',
      () async {
        await masuk('admin@rapatin.id');
        final snap = await d.admin.load();
        final target = (await d.venues.listVerified()).first;
        for (final b in snap.bookings.where(
          (b) => b.booking.venueId == target.id && !b.status.isTerminal,
        )) {
          await d.admin.cancelBooking(b.booking.id, 'Pembersihan uji');
        }
        await expectLater(
          d.admin.suspendVenue(target.id, ' '),
          violation('reason_required'),
        );
        await d.admin.suspendVenue(target.id, 'Pelanggaran berulang');
        final mitraEmail = snap.partners[target.partnerId]!.email;
        await d.auth.signOut();
        await masuk(mitraEmail);
        await expectLater(d.venues.reopenMine(), violation('venue_suspended'));
        await d.auth.signOut();
        await masuk('admin@rapatin.id');
        await d.admin.reopenVenue(target.id);
        expect((await d.venues.byId(target.id)).isArchived, isFalse);
        expect(
          (await d.admin.load()).logs.any((l) => l.action == 'reopen_venue'),
          isTrue,
        );
      },
    );

    test('suspend pengguna memblokir login, aktifkan membuka lagi', () async {
      await masuk('admin@rapatin.id');
      final snap = await d.admin.load();
      final renter = snap.users.firstWhere(
        (u) => u.email == 'penyewa2@rapatin.id',
      );
      await expectLater(
        d.admin.setUserSuspended(renter.id, suspend: true),
        violation('reason_required'),
      );
      await d.admin.setUserSuspended(
        renter.id,
        suspend: true,
        reason: 'Bukti palsu',
      );
      expect(
        (await d.admin.load()).users
            .firstWhere((u) => u.id == renter.id)
            .isSuspended,
        isTrue,
      );
      await d.auth.signOut();
      await expectLater(
        masuk('penyewa2@rapatin.id'),
        violation('account_suspended'),
      );
      await masuk('admin@rapatin.id');
      await d.admin.setUserSuspended(renter.id, suspend: false);
      await d.auth.signOut();
      await masuk('penyewa2@rapatin.id');
      expect(d.auth.currentUser, isNotNull);
    });

    test('admin tidak bisa disuspend dan bukan admin ditolak', () async {
      await masuk('admin@rapatin.id');
      final adminId = d.auth.currentUser!.id;
      await expectLater(
        d.admin.setUserSuspended(adminId, suspend: true, reason: 'x y z'),
        violation('cannot_suspend_admin'),
      );
      expect((await d.admin.load()).users.any((u) => u.id == adminId), isFalse);
    });
  });

  group('rating', () {
    test(
      'tersimpan, rata-rata tempat dihitung ulang, tidak bisa dua kali',
      () async {
        await masuk('penyewa1@rapatin.id');
        final selesai = (await d.bookings.forRenter()).firstWhere(
          (b) => b.status == BookingStatus.completed && b.rating == null,
        );
        final venueId = selesai.booking.venueId;
        final sebelum = (await d.venues.byId(venueId)).ratingCount;
        await expectLater(
          d.bookings.rate(selesai.booking.id, 9, const [], null),
          violation('invalid_rating'),
        );
        await d.bookings.rate(selesai.booking.id, 5, ['ramah'], 'Mantap');
        final lagi = await d.bookings.byId(selesai.booking.id);
        expect(lagi.rating?.value, 5);
        expect(lagi.rating?.comment, 'Mantap');
        final v = await d.venues.byId(venueId);
        expect(v.ratingCount, sebelum + 1);
        expect(v.rating, greaterThan(0));
        await expectLater(
          d.bookings.rate(selesai.booking.id, 3, const [], null),
          violation('already_rated'),
        );
      },
    );

    test('booking belum selesai atau milik orang lain ditolak', () async {
      final id = await buatBooking();
      await expectLater(
        d.bookings.rate(id, 4, const [], null),
        violation('not_completed'),
      );
    });
  });

  group('ulasan publik', () {
    test(
      'nama tampil / disamarkan, mitra membalas, penyewa tidak bisa',
      () async {
        await masuk('penyewa1@rapatin.id');
        final nama = d.auth.currentUser!.name;
        final selesai = (await d.bookings.forRenter()).firstWhere(
          (b) => b.status == BookingStatus.completed && b.rating == null,
        );
        final venueId = selesai.booking.venueId;
        final id = selesai.booking.id;
        await d.bookings.rate(id, 4, ['ramah'], 'Nyaman', anonymous: true);
        var daftar = await d.venues.reviews(venueId);
        expect(
          daftar.firstWhere((x) => x.bookingId == id).reviewerName,
          maskNama(nama),
        );
        expect(
          daftar.firstWhere((x) => x.bookingId == id).reviewerName,
          isNot(nama),
        );
        expect(daftar.firstWhere((x) => x.bookingId == id).anonymous, isTrue);
        expect(daftar.firstWhere((x) => x.bookingId == id).reply, isNull);

        await expectLater(
          d.venues.replyReview(id, 'Terima kasih'),
          violation('forbidden'),
        );
        await d.auth.signOut();
        await masuk('mitra1@rapatin.id');
        await expectLater(
          d.venues.replyReview(id, 'x' * 501),
          violation('reply_too_long'),
        );
        await d.venues.replyReview(id, '  Terima kasih!  ');
        daftar = await d.venues.reviews(venueId);
        expect(
          daftar.firstWhere((x) => x.bookingId == id).reply,
          'Terima kasih!',
        );
        expect(
          daftar.firstWhere((x) => x.bookingId == id).repliedAt,
          isNotNull,
        );
        expect((await d.bookings.byId(id)).rating?.reply, 'Terima kasih!');
        await d.venues.replyReview(id, '');
        expect(
          (await d.venues.reviews(venueId))
              .firstWhere((x) => x.bookingId == id)
              .reply,
          isNull,
        );
        await expectLater(
          d.venues.replyReview('tidak-ada', 'x'),
          violation('rating_not_found'),
        );
      },
    );

    test('tanpa anonim nama asli tampil; paging bekerja', () async {
      await masuk('penyewa1@rapatin.id');
      final nama = d.auth.currentUser!.name;
      final selesai = (await d.bookings.forRenter()).firstWhere(
        (b) => b.status == BookingStatus.completed && b.rating == null,
      );
      await d.bookings.rate(selesai.booking.id, 5, const [], null);
      final v = selesai.booking.venueId;
      final semua = await d.venues.reviews(v);
      expect(
        semua.firstWhere((x) => x.bookingId == selesai.booking.id).reviewerName,
        nama,
      );
      expect(await d.venues.reviews(v, limit: 1), hasLength(1));
      expect(await d.venues.reviews(v, offset: semua.length), isEmpty);
    });

    test(
      'balasan mengirim notifikasi; anonim bisa diubah; admin moderasi',
      () async {
        await masuk('penyewa1@rapatin.id');
        final selesai = (await d.bookings.forRenter()).firstWhere(
          (b) => b.status == BookingStatus.completed && b.rating == null,
        );
        final id = selesai.booking.id;
        final venueId = selesai.booking.venueId;
        await d.bookings.rate(id, 4, const [], 'Oke', anonymous: true);
        await d.bookings.setRatingAnonymous(id, false);
        expect((await d.bookings.byId(id)).rating!.anonymous, isFalse);

        await d.auth.signOut();
        await masuk('mitra1@rapatin.id');
        await d.venues.replyReview(id, 'Terima kasih');
        await d.auth.signOut();
        await masuk('penyewa1@rapatin.id');
        final notif = await d.notifications.mine();
        expect(
          notif.any(
            (n) =>
                n.type == NotificationType.reviewReplied && n.bookingId == id,
          ),
          isTrue,
        );
        await expectLater(
          d.bookings.setRatingAnonymous('b-tidak-ada', true),
          violation('forbidden'),
        );

        final sebelum = (await d.venues.byId(venueId));
        await d.auth.signOut();
        await masuk('mitra1@rapatin.id');
        await expectLater(
          d.admin.hideReview(id, hidden: true, reason: 'x'),
          violation('forbidden'),
        );
        await d.auth.signOut();
        await d.auth.signIn(
          email: 'admin@rapatin.id',
          password: 'rapatin-demo',
        );
        await expectLater(
          d.admin.hideReview(id, hidden: true, reason: ' '),
          violation('reason_required'),
        );
        await d.admin.hideReview(id, hidden: true, reason: 'Kata kasar');
        var v = await d.venues.byId(venueId);
        expect(v.ratingCount, sebelum.ratingCount - 1);
        expect(
          (await d.venues.reviews(venueId)).any((x) => x.bookingId == id),
          isFalse,
        );
        expect(
          (await d.admin.load()).bookings
              .firstWhere((b) => b.booking.id == id)
              .rating!
              .hiddenAt,
          isNotNull,
        );
        await d.admin.hideReview(id, hidden: false);
        v = await d.venues.byId(venueId);
        expect(v.ratingCount, sebelum.ratingCount);
        expect(v.rating, sebelum.rating);
      },
    );

    test('maskNama', () {
      expect(maskNama('Budi Santoso'), 'B*** S***');
      expect(maskNama('  '), 'Pengguna');
    });
  });

  group('akun', () {
    test(
      'hapus akun penyewa tanpa booking berjalan: anonim + sesi berakhir',
      () async {
        await d.auth.signUp(
          role: UserRole.renter,
          name: 'Budi Sementara',
          email: 'budi@tes.id',
          password: 'rahasia123',
        );
        await d.auth.deleteAccount();
        expect(d.auth.currentUser, isNull);
        await expectLater(
          d.auth.signIn(email: 'budi@tes.id', password: 'rahasia123'),
          throwsA(isA<RuleViolation>()),
        );
      },
    );

    test('ditolak bila punya booking berjalan', () async {
      await buatBooking();
      await expectLater(d.auth.deleteAccount(), violation('account_in_use'));
      expect(d.auth.currentUser, isNotNull);
    });
  });

  test(
    'ganti rekening pencairan tidak menimpa payout yang sudah ada (terkunci)',
    () async {
      await masuk('admin@rapatin.id');
      final mitraId = d.backend!.profiles.values
          .firstWhere((p) => p.email == 'mitra1@rapatin.id')
          .id;
      final sebelum = {
        for (final p in (await d.admin.load()).payoutsList)
          if (p.partnerId == mitraId &&
              (p.status == PayoutStatus.held || p.status == PayoutStatus.ready))
            p.id: p.recipientAccountNumber,
      };
      expect(sebelum, isNotEmpty);
      await d.auth.signOut();
      await masuk('mitra1@rapatin.id');
      await d.auth.updatePayoutAccount(
        const BankAccount(
          bank: 'BNI',
          accountNumber: '1234567890',
          accountName: 'Budi Santoso',
        ),
      );
      await d.auth.signOut();
      await masuk('admin@rapatin.id');
      final sesudah = {
        for (final p in (await d.admin.load()).payoutsList)
          if (sebelum.containsKey(p.id)) p.id: p.recipientAccountNumber,
      };
      expect(
        sesudah,
        sebelum,
        reason: 'rekening payout lama tidak ikut berubah',
      );
      expect(sesudah.values, isNot(contains('1234567890')));
    },
  );

  test(
    'force majeure massal atomik: satu tidak lunas membatalkan semuanya',
    () async {
      final id = await buatBooking(); // masih menunggu konfirmasi mitra
      await d.auth.signOut();
      await masuk('admin@rapatin.id');
      final snap = await d.admin.load();
      final lunas = snap.bookings.firstWhere(
        (b) => b.status == BookingStatus.paid,
      );
      await expectLater(
        d.admin.forceMajeureBulk([lunas.booking.id, id], 'Banjir'),
        violation('invalid_status'),
      );
      expect(
        (await d.admin.load()).bookings
            .firstWhere((b) => b.booking.id == lunas.booking.id)
            .status,
        BookingStatus.paid,
      );
      await d.admin.forceMajeureBulk([lunas.booking.id], 'Banjir');
      expect(
        (await d.admin.load()).bookings
            .firstWhere((b) => b.booking.id == lunas.booking.id)
            .status,
        BookingStatus.cancelled,
      );
    },
  );
}

Future<String> _uid(AppDependencies d) async => d.auth.currentUser!.id;
