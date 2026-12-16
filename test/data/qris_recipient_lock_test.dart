import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/account.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/enums.dart';

final t0 = DateTime(2026, 12, 7, 12);
final renter = SeedData.renterIds[0];
final partner = SeedData.partnerIds[0];
final admin = SeedData.adminId;
final vip = Ids.of('room', 2);
const acc = BankAccount(
  bank: 'BCA',
  accountNumber: '8830012345',
  accountName: 'Alden Pratama',
);
const baru = BankAccount(
  bank: 'BNI',
  accountNumber: '1234567890',
  accountName: 'Mitra Baru',
);

void main() {
  late InMemoryBackend b;
  late DateTime now;
  setUp(() {
    now = t0;
    b = InMemoryBackend(clock: () => now);
    SeedData.load(b, now: t0);
  });

  String create(int days) => b
      .createBooking(
        renterId: renter,
        organizationId: Ids.of('organization', 1),
        roomId: vip,
        startsAt: DateTime(2026, 12, 7 + days, 10),
        endsAt: DateTime(2026, 12, 7 + days, 12),
        guestCount: 20,
        eventName: 'Rapat',
        acceptedVenueRules: true,
      )
      .id;

  String lunas(String id) {
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    final p = b.submitPaymentProof(
      renterId: renter,
      bookingId: id,
      bytes: Uint8List.fromList(List.generate(40, (i) => i + 3)),
      senderBank: 'BCA',
      senderAccountName: 'Alden Pratama',
    );
    b.verifyPayment(
      adminId: admin,
      paymentId: p.id,
      accept: true,
      amount: b.booking(id).totalAmount,
    );
    return id;
  }

  String? kode(void Function() f) {
    try {
      f();
    } on RuleViolation catch (e) {
      return e.code;
    }
    return null;
  }

  void gantiQris() => b.setQris(
    adminId: admin,
    emv: 'EMV-BARU-${b.qrisVersions.length}',
    merchantName: 'MERCHANT BARU',
  );

  group('QRIS terkunci per transaksi', () {
    test('QRIS baru hanya untuk booking sesudahnya; pindah satu per satu', () {
      final a = create(10);
      final lama = b.booking(a).qrisVersionId;
      expect(lama, isNotNull);
      gantiQris();
      final c = create(12);
      expect(b.booking(a).qrisVersionId, lama);
      expect(b.booking(c).qrisVersionId, isNot(lama));

      b.moveBookingQris(adminId: admin, bookingId: a, reason: 'tutup');
      expect(b.booking(a).qrisVersionId, b.booking(c).qrisVersionId);
      expect(
        kode(
          () => b.moveBookingQris(adminId: admin, bookingId: a, reason: 'x'),
        ),
        'already_processed',
      );
      expect(
        kode(() => b.moveBookingQris(adminId: admin, bookingId: c, reason: '')),
        'reason_required',
      );
    });

    test('pindah massal dan batal massal hanya booking belum bayar', () {
      final a = create(10);
      final lama = b.booking(a).qrisVersionId!;
      final p = create(12);
      lunas(p); // dibayar di QRIS lama → tak boleh dibatalkan massal
      gantiQris();
      final r = b.cancelBookingsByQris(
        adminId: admin,
        versionId: lama,
        reason: 'merchant tutup',
      );
      expect(b.booking(a).status, BookingStatus.cancelled);
      expect(b.booking(p).status, BookingStatus.paid);
      expect(r.cancelled, greaterThanOrEqualTo(1));

      final d = create(14);
      gantiQris();
      final n = b.moveQrisBulk(
        adminId: admin,
        versionId: b.booking(d).qrisVersionId!,
        reason: 'pindah',
      );
      expect(n, greaterThanOrEqualTo(1));
      expect(b.booking(d).qrisVersionId, b.activeQrisVersion());
    });
  });

  group('rekening terkunci', () {
    test('refund hanya boleh diisi sekali', () {
      final id = lunas(create(10));
      b.cancelBooking(actorId: renter, bookingId: id, refundAccount: acc);
      expect(
        kode(
          () => b.submitRefundAccount(
            renterId: renter,
            bookingId: id,
            account: baru,
          ),
        ),
        'refund_account_locked',
      );
    });

    test('koreksi wajib thread bukti milik pemilik, tanpa batas jumlah', () {
      final id = lunas(create(10));
      final payout = b.payouts.values.firstWhere((p) => p.bookingId == id);
      String koreksi(String? thread, BankAccount a) => kode(
        () => b.correctRecipient(
          adminId: admin,
          kind: RecipientKind.payout,
          itemId: payout.id,
          threadId: thread,
          account: a,
          reason: 'salah ketik',
        ),
      ).toString();

      expect(koreksi(null, baru), 'correction_evidence_required');

      // Pesan SEBELUM payout dibuat bukan bukti.
      final lamaThread = b.openSupportThread(
        userId: partner,
        subject: 'Rekening',
        body: 'rekening salah',
      );
      now = now.add(const Duration(minutes: 5));
      expect(koreksi(lamaThread.id, baru), 'correction_evidence_required');

      // Thread milik orang lain bukan bukti.
      final lain = b.openSupportThread(
        userId: renter,
        subject: 'Lain',
        body: 'halo',
      );
      expect(koreksi(lain.id, baru), 'correction_evidence_required');

      final t = b.openSupportThread(
        userId: partner,
        subject: 'Ganti rekening',
        body: 'mohon ganti rekening pencairan',
      );
      expect(
        koreksi(t.id, const BankAccount(bank: 'BNI', accountName: 'x')),
        'recipient_account_invalid',
      );
      expect(koreksi(t.id, baru), 'null');
      expect(b.payouts[payout.id]!.recipientBank, 'BNI');
      expect(koreksi(t.id, acc), 'null'); // koreksi kedua diizinkan
      expect(b.recipientCorrections.length, 2);
    });
  });
}
