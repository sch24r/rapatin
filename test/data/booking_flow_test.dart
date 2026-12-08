import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/domain/enums.dart';

/// Alur lintas peran lewat repository bersama (kontrak yang sama dengan RPC).
void main() {
  late AppDependencies d;
  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    d = deps;
  });

  Future<void> masuk(String email) =>
      d.auth.signIn(email: email, password: 'rapatin-demo');

  Future<String> buat() async {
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

  test(
    'penyewa pesan → mitra terima → bayar → admin verifikasi → lunas',
    () async {
      final id = await buat();
      expect(
        (await d.bookings.byId(id)).status,
        BookingStatus.pendingConfirmation,
      );
      // Kontak kafe tersembunyi sebelum lunas.
      expect((await d.bookings.byId(id)).contact, isNull);

      await d.auth.signOut();
      await masuk('mitra1@rapatin.id');
      expect(
        (await d.bookings.forPartner()).any((b) => b.booking.id == id),
        isTrue,
        reason: 'booking penyewa langsung terlihat mitra',
      );
      await d.bookings.respond(id, accept: true);

      await d.auth.signOut();
      await masuk('penyewa1@rapatin.id');
      var v = await d.bookings.byId(id);
      expect(v.status, BookingStatus.awaitingPayment);
      v = await d.bookings.submitProof(
        id,
        PaymentProofInput(
          bytes: Uint8List.fromList(List.generate(64, (i) => i * 3 % 251)),
          transferredAmount: v.booking.totalAmount,
          senderBank: 'BCA',
          senderAccountName: 'Penyewa Uji',
        ),
      );
      expect(v.status, BookingStatus.awaitingVerification);

      await d.auth.signOut();
      await masuk('admin@rapatin.id');
      final snap = await d.admin.load();
      final bayar = snap.bookings
          .firstWhere((b) => b.booking.id == id)
          .payments
          .single;
      await d.admin.verifyPayment(bayar.id, accept: true);

      await d.auth.signOut();
      await masuk('penyewa1@rapatin.id');
      v = await d.bookings.byId(id);
      expect(v.status, BookingStatus.paid);
      expect(v.contact, isNotNull, reason: 'kontak terbuka setelah lunas');
      expect(v.booking.cancelDeadline, isNotNull);
    },
  );

  test('bukti yang sama tidak bisa dipakai booking lain', () async {
    final a = await buat();
    await d.auth.signOut();
    await masuk('mitra1@rapatin.id');
    await d.bookings.respond(a, accept: true);
    await d.auth.signOut();
    await masuk('penyewa1@rapatin.id');
    final bytes = Uint8List.fromList(List.generate(64, (i) => (i * 7) % 251));
    final v = await d.bookings.byId(a);
    await d.bookings.submitProof(
      a,
      PaymentProofInput(
        bytes: bytes,
        transferredAmount: v.booking.totalAmount,
        senderBank: 'BCA',
        senderAccountName: 'Penyewa Uji',
      ),
    );
    // Booking kedua di slot lain memakai struk yang sama.
    final venue = (await d.venues.listVerified()).first;
    final room = venue.rooms.firstWhere((r) => r.isActive);
    final org = (await d.organizations.mine()).first;
    final mulai = DateTime(
      appNow().year,
      appNow().month,
      appNow().day,
    ).add(const Duration(days: 15, hours: 13));
    final b2 = (await d.bookings.create(
      NewBooking(
        organizationId: org.id,
        roomId: room.id,
        startsAt: mulai,
        endsAt: mulai.add(const Duration(hours: 2)),
        guestCount: room.capacityMin,
        eventName: 'Rapat dua',
        acceptedVenueRules: true,
      ),
    )).booking.id;
    await d.auth.signOut();
    await masuk('mitra1@rapatin.id');
    await d.bookings.respond(b2, accept: true);
    await d.auth.signOut();
    await masuk('penyewa1@rapatin.id');
    final v2 = await d.bookings.byId(b2);
    expect(
      d.bookings.submitProof(
        b2,
        PaymentProofInput(
          bytes: bytes,
          transferredAmount: v2.booking.totalAmount,
          senderBank: 'BCA',
          senderAccountName: 'Penyewa Uji',
        ),
      ),
      throwsA(isA<RuleViolation>()),
    );
  });

  test('QRIS kosong memblokir booking baru', () async {
    setupLocator(
      deps: AppDependencies.dummy(withQris: false, latency: Duration.zero),
    );
    d = deps;
    await expectLater(buat(), throwsA(isA<RuleViolation>()));
  });

  test('batal saat menunggu verifikasi menolak bukti pending', () async {
    final id = await buat();
    await d.auth.signOut();
    await masuk('mitra1@rapatin.id');
    await d.bookings.respond(id, accept: true);
    await d.auth.signOut();
    await masuk('penyewa1@rapatin.id');
    final v = await d.bookings.byId(id);
    await d.bookings.submitProof(
      id,
      PaymentProofInput(
        bytes: Uint8List.fromList(List.generate(64, (i) => i * 5 % 251)),
        transferredAmount: v.booking.totalAmount,
        senderBank: 'BCA',
        senderAccountName: 'Penyewa Uji',
      ),
    );
    await d.bookings.cancel(id, reason: 'Batal');
    final after = await d.bookings.byId(id);
    expect(
      after.payments.where((p) => p.status == PaymentStatus.pending),
      isEmpty,
    );
  });
}
