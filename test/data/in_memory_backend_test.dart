import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/core/policy/booking_policy.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/enums.dart';

// Senin 7 Des 2026, 12.00 (WIB).
final t0 = DateTime(2026, 12, 7, 12);
final renter = SeedData.renterIds[0];
final partner = SeedData.partnerIds[0]; // King Kong
final admin = SeedData.adminId;
final vip = Ids.of('room', 2);
const acc = BankAccount(
  bank: 'BCA',
  accountNumber: '8830012345',
  accountName: 'Alden Pratama',
);

Uint8List proof(int n) => Uint8List.fromList(List.generate(40, (i) => i + n));

void main() {
  late InMemoryBackend b;
  late DateTime now;
  setUp(() {
    now = t0;
    b = InMemoryBackend(clock: () => now);
    SeedData.load(b, now: t0);
  });

  void at(DateTime t) {
    now = t;
    b.tick();
  }

  String create({
    int days = 10,
    int hour = 10,
    int hours = 2,
    int guests = 20,
  }) => b
      .createBooking(
        renterId: renter,
        organizationId: Ids.of('organization', 1),
        roomId: vip,
        startsAt: DateTime(2026, 12, 7 + days, hour),
        endsAt: DateTime(2026, 12, 7 + days, hour + hours),
        guestCount: guests,
        eventName: 'Rapat',
        acceptedVenueRules: true,
      )
      .id;

  String payFlow(String id) {
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    final p = b.submitPaymentProof(
      renterId: renter,
      bookingId: id,
      bytes: proof(id.hashCode & 0xff),
      transferredAmount: b.booking(id).totalAmount,
      senderBank: 'BCA',
      senderAccountName: 'Alden Pratama',
    );
    b.verifyPayment(adminId: admin, paymentId: p.id, accept: true);
    return p.id;
  }

  RuleViolation? fails(void Function() f) {
    try {
      f();
    } on RuleViolation catch (e) {
      return e;
    }
    return null;
  }

  test('seed memuat semua status & QRIS', () {
    expect(b.settings.hasQris, isTrue);
    for (final s in BookingStatus.values) {
      expect(
        b.bookings.values.any((x) => x.status == s),
        isTrue,
        reason: s.name,
      );
    }
  });

  test(
    'alur normal: diterima → bukti → lunas, kontak terbuka setelah lunas',
    () {
      final id = create();
      var v = b.view(b.booking(id), as_: UserRole.renter);
      expect(v.contact, isNull); // kontak disembunyikan
      expect(v.booking.price.total, v.booking.totalAmount);

      b.respondBooking(partnerId: partner, bookingId: id, accept: true);
      final acceptedB = b.booking(id);
      expect(acceptedB.status, BookingStatus.awaitingPayment);
      expect(acceptedB.uniqueCode, inInclusiveRange(1, 999));
      expect(acceptedB.paymentDeadline, t0.add(const Duration(minutes: 120)));
      expect(b.view(acceptedB, as_: UserRole.renter).contact, isNull);

      final pid = b
          .submitPaymentProof(
            renterId: renter,
            bookingId: id,
            bytes: proof(77),
            transferredAmount: b.booking(id).totalAmount,
            senderBank: 'BCA',
            senderAccountName: 'Alden Pratama',
          )
          .id;
      b.verifyPayment(adminId: admin, paymentId: pid, accept: true);
      final paid = b.booking(id);
      expect(paid.status, BookingStatus.paid);
      expect(paid.cancelDeadline, DateTime(2026, 12, 16, 10));
      v = b.view(paid, as_: UserRole.renter);
      expect(v.contact, isNotNull);
      expect(v.payout!.status, PayoutStatus.held);
      expect(v.payout!.net, paid.price.net);
      expect(b.view(paid, as_: UserRole.partner).contact, isNotNull);
    },
  );

  test('QRIS kosong memblokir booking baru', () {
    b.clearQris(adminId: admin);
    expect(fails(create)?.code, 'qris_unavailable');
    b.setQris(adminId: admin, emv: SeedData.sampleQris(), merchantName: 'X');
    expect(fails(create), isNull);
  });

  test('hanya admin yang boleh mengubah QRIS', () {
    expect(
      fails(() => b.setQris(adminId: renter, emv: 'x', merchantName: 'x'))
          ?.code,
      'forbidden',
    );
  });

  test('respons mitra: lewat 60 menit jam buka → kedaluwarsa', () {
    final id = create();
    at(t0.add(const Duration(minutes: 51)));
    expect(
      b.notifications.values.any(
        (n) => n.type == NotificationType.responseReminder,
      ),
      isTrue,
    );
    at(t0.add(const Duration(minutes: 61)));
    expect(b.booking(id).status, BookingStatus.expired);
    expect(
      fails(
        () => b.respondBooking(partnerId: partner, bookingId: id, accept: true),
      )?.code,
      'invalid_status',
    );
  });

  test('booking malam hari: batas respons lanjut saat kafe buka', () {
    now = DateTime(2026, 12, 7, 21, 30); // tutup 22.00
    b.tick();
    final id = create();
    expect(b.booking(id).responseDeadline, DateTime(2026, 12, 8, 10, 30));
    at(DateTime(2026, 12, 8, 9, 0));
    expect(b.booking(id).status, BookingStatus.pendingConfirmation);
  });

  test('mitra menolak wajib alasan', () {
    final id = create();
    expect(
      fails(
        () =>
            b.respondBooking(partnerId: partner, bookingId: id, accept: false),
      )?.code,
      'reason_required',
    );
    b.respondBooking(
      partnerId: partner,
      bookingId: id,
      accept: false,
      reason: RejectReason.event,
    );
    expect(b.booking(id).status, BookingStatus.rejected);
    expect(b.booking(id).rejectReason, RejectReason.event);
  });

  test('batas bayar 120 menit; lewat → kedaluwarsa dan slot terbuka', () {
    final id = create();
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    at(t0.add(const Duration(minutes: 106)));
    expect(
      b.notifications.values.any(
        (n) => n.type == NotificationType.paymentReminder && n.bookingId == id,
      ),
      isTrue,
    );
    at(t0.add(const Duration(minutes: 121)));
    expect(b.booking(id).status, BookingStatus.expired);
    expect(fails(create), isNull); // slot kembali bebas
  });

  test('acara hari yang sama: batas bayar 30 menit', () {
    final id = create(days: 0, hour: 16);
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    expect(b.booking(id).paymentDeadline, t0.add(const Duration(minutes: 30)));
  });

  test('lead time minimum 3 jam', () {
    expect(fails(() => create(days: 0, hour: 14))?.code, 'invalid_range');
  });

  test('pembekuan waktu bayar saat bukti dikirim', () {
    final id = create();
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    at(t0.add(const Duration(minutes: 90)));
    b.submitPaymentProof(
      renterId: renter,
      bookingId: id,
      bytes: proof(1),
      transferredAmount: b.booking(id).totalAmount,
      senderBank: 'BCA',
      senderAccountName: 'Alden Pratama',
    );
    expect(b.booking(id).paymentPausedRemainingSeconds, 30 * 60);
    at(t0.add(const Duration(hours: 5))); // admin lama → tidak kedaluwarsa
    expect(b.booking(id).status, BookingStatus.awaitingVerification);
  });

  test('nama pengirim wajib; bukti duplikat ditolak', () {
    final id = create();
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    expect(
      fails(
        () => b.submitPaymentProof(
          renterId: renter,
          bookingId: id,
          bytes: proof(2),
          transferredAmount: 1,
          senderBank: 'BCA',
          senderAccountName: ' ',
        ),
      )?.code,
      'sender_name_required',
    );
    final id2 = create(days: 11);
    b.respondBooking(partnerId: partner, bookingId: id2, accept: true);
    b.submitPaymentProof(
      renterId: renter,
      bookingId: id,
      bytes: proof(3),
      transferredAmount: 1,
      senderBank: 'BCA',
      senderAccountName: 'Alden',
    );
    expect(
      fails(
        () => b.submitPaymentProof(
          renterId: renter,
          bookingId: id2,
          bytes: proof(3),
          transferredAmount: 1,
          senderBank: 'BCA',
          senderAccountName: 'Alden',
        ),
      )?.code,
      'duplicate_proof',
    );
  });

  test('bukti ditolak: 30 menit unggah ulang, maks 2×, ke-3 → kedaluwarsa', () {
    final id = create();
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    for (var i = 1; i <= 3; i++) {
      final p = b.submitPaymentProof(
        renterId: renter,
        bookingId: id,
        bytes: proof(10 + i),
        transferredAmount: 1,
        senderBank: 'BCA',
        senderAccountName: 'Alden',
      );
      b.verifyPayment(
        adminId: admin,
        paymentId: p.id,
        accept: false,
        rejectReason: 'Buram',
      );
      if (i < 3) {
        final bk = b.booking(id);
        expect(bk.status, BookingStatus.awaitingPayment);
        expect(bk.paymentDeadline, now.add(const Duration(minutes: 30)));
      }
    }
    expect(b.booking(id).status, BookingStatus.expired);
  });

  test('bukti ditolak lalu tidak diunggah ulang 30 menit → kedaluwarsa', () {
    final id = create();
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    final p = b.submitPaymentProof(
      renterId: renter,
      bookingId: id,
      bytes: proof(20),
      transferredAmount: 1,
      senderBank: 'BCA',
      senderAccountName: 'Alden',
    );
    b.verifyPayment(
      adminId: admin,
      paymentId: p.id,
      accept: false,
      rejectReason: 'Nominal kurang',
    );
    at(now.add(const Duration(minutes: 31)));
    expect(b.booking(id).status, BookingStatus.expired);
  });

  test('double booking & jeda 30 menit', () {
    final id = create(hour: 10); // 10–12
    b.respondBooking(partnerId: partner, bookingId: id, accept: true);
    expect(fails(() => create(hour: 12))?.code, 'slot_taken'); // 12.00 < 12.30
    expect(fails(() => create(hour: 11, hours: 2)), isNotNull);
    // 12.30 aman
    expect(
      fails(
        () => b.createBooking(
          renterId: renter,
          organizationId: Ids.of('organization', 1),
          roomId: vip,
          startsAt: DateTime(2026, 12, 17, 12, 30),
          endsAt: DateTime(2026, 12, 17, 14, 30),
          guestCount: 20,
          eventName: 'X',
          acceptedVenueRules: true,
        ),
      ),
      isNull,
    );
  });

  group('pembatalan', () {
    test('sebelum lunas: bebas, tanpa uang', () {
      final id = create();
      b.cancelBooking(actorId: renter, bookingId: id);
      expect(b.booking(id).status, BookingStatus.cancelled);
      expect(b.cancellations.values.any((c) => c.bookingId == id), isFalse);
      expect(fails(create), isNull);
    });

    test('lunas, ≥ H-1: refund total − Rp3.000 wajib rekening', () {
      final id = create();
      payFlow(id);
      expect(
        fails(() => b.cancelBooking(actorId: renter, bookingId: id))?.code,
        'refund_account_required',
      );
      b.cancelBooking(actorId: renter, bookingId: id, refundAccount: acc);
      final c = b.cancellations.values.firstWhere((c) => c.bookingId == id);
      expect(c.refundAmount, b.booking(id).totalAmount - 3000);
      expect(c.status, RefundStatus.processing);
      expect(
        b.payouts.values.firstWhere((p) => p.bookingId == id).status,
        PayoutStatus.cancelled,
      );
      final done = b.completeRefund(
        adminId: admin,
        cancellationId: c.id,
        reference: 'TRF-1234',
        sentFrom: const BankAccount(bank: 'BCA', accountName: 'PT Rapatin'),
      );
      expect(done.status, RefundStatus.done);
      expect(done.sentFromAccountName, 'PT Rapatin');
    });

    test('lunas, lewat H-1: tidak ada refund, dana jadi hak mitra', () {
      final id = create(days: 10);
      payFlow(id);
      at(DateTime(2026, 12, 16, 10, 1)); // 1 menit lewat H-1
      b.cancelBooking(actorId: renter, bookingId: id);
      final c = b.cancellations.values.firstWhere((c) => c.bookingId == id);
      expect(c.refundAmount, 0);
      expect(c.status, RefundStatus.done);
      final p = b.payouts.values.firstWhere((p) => p.bookingId == id);
      expect(p.status, isNot(PayoutStatus.cancelled));
    });

    test('mitra batal setelah lunas: refund 100% + penalti', () {
      final id = create();
      payFlow(id);
      expect(
        fails(() => b.cancelBooking(actorId: partner, bookingId: id))?.code,
        'reason_required',
      );
      b.cancelBooking(actorId: partner, bookingId: id, reason: 'Renovasi');
      final c = b.cancellations.values.firstWhere((c) => c.bookingId == id);
      expect(c.refundAmount, b.booking(id).totalAmount);
      expect(b.penaltyCount(partner), 1);
      expect(
        b.notifications.values.any(
          (n) =>
              n.type == NotificationType.bookingCancelledByPartner &&
              n.bookingId == id,
        ),
        isTrue,
      );
    });

    test('mitra batal sebelum lunas: tanpa penalti', () {
      final id = create();
      b.respondBooking(partnerId: partner, bookingId: id, accept: true);
      b.cancelBooking(actorId: partner, bookingId: id, reason: 'Penuh');
      expect(b.penaltyCount(partner), 0);
    });

    test('force majeure admin: 100% tanpa penalti', () {
      final id = create();
      payFlow(id);
      b.cancelBooking(
        actorId: admin,
        bookingId: id,
        reason: 'Banjir',
        forceMajeure: true,
      );
      final c = b.cancellations.values.firstWhere((c) => c.bookingId == id);
      expect(c.refundAmount, b.booking(id).totalAmount);
      expect(c.forceMajeure, isTrue);
      expect(b.penaltyCount(partner), 0);
      expect(
        fails(
          () => b.cancelBooking(
            actorId: partner,
            bookingId: id,
            reason: 'x',
            forceMajeure: true,
          ),
        ),
        isNotNull,
      );
    });
  });

  group('hari-H', () {
    late String id;
    setUp(() {
      id = create(days: 3, hour: 10);
      payFlow(id);
    });

    test('check-in lalu selesai, payout siap H+1', () {
      final code = b.booking(id).code;
      expect(
        fails(() => b.checkIn(partnerId: partner, code: code))?.code,
        'too_early',
      );
      at(DateTime(2026, 12, 10, 9, 40));
      b.checkIn(partnerId: partner, code: code);
      expect(
        fails(() => b.checkIn(partnerId: partner, code: code))?.code,
        'already_checked_in',
      );
      at(DateTime(2026, 12, 10, 12));
      expect(b.booking(id).status, BookingStatus.completed);
      expect(
        b.payouts.values.firstWhere((p) => p.bookingId == id).status,
        PayoutStatus.held,
      );
      at(DateTime(2026, 12, 11, 12));
      final p = b.payouts.values.firstWhere((p) => p.bookingId == id);
      expect(p.status, PayoutStatus.ready);
      b.markPayoutsPaid(
        adminId: admin,
        payoutIds: [p.id],
        reference: 'TRF-0099',
        sentFrom: const BankAccount(bank: 'BCA', accountName: 'PT Rapatin'),
      );
      expect(b.payouts[p.id]!.status, PayoutStatus.paid);
    });

    test('tanpa check-in 30 menit → no-show, dana hak mitra', () {
      at(DateTime(2026, 12, 10, 10, 29));
      expect(b.booking(id).status, BookingStatus.paid);
      at(DateTime(2026, 12, 10, 10, 30));
      expect(b.booking(id).status, BookingStatus.noShow);
      at(DateTime(2026, 12, 11, 12));
      expect(
        b.payouts.values.firstWhere((p) => p.bookingId == id).status,
        PayoutStatus.ready,
      );
    });

    test('pengingat: H-1 penyewa, 2 jam mitra, tanpa duplikat', () {
      at(DateTime(2026, 12, 9, 10));
      at(DateTime(2026, 12, 9, 10, 5));
      expect(
        b.notifications.values
            .where(
              (n) =>
                  n.type == NotificationType.eventReminderRenter &&
                  n.bookingId == id,
            )
            .length,
        1,
      );
      at(DateTime(2026, 12, 10, 8));
      expect(
        b.notifications.values
            .where(
              (n) =>
                  n.type == NotificationType.eventReminderPartner &&
                  n.bookingId == id,
            )
            .length,
        1,
      );
    });

    test('sengketa penyewa menahan payout; admin putuskan sebagian', () {
      at(DateTime(2026, 12, 10, 9, 40));
      b.checkIn(partnerId: partner, code: b.booking(id).code);
      expect(
        fails(
          () => b.openDispute(
            reporterId: renter,
            bookingId: id,
            description: 'Proyektor mati total',
            evidencePaths: ['a.jpg'],
          ),
        )?.code,
        'dispute_window',
      );
      at(DateTime(2026, 12, 10, 10, 30));
      expect(
        fails(
          () => b.openDispute(
            reporterId: renter,
            bookingId: id,
            description: 'Proyektor mati total',
            evidencePaths: [],
          ),
        )?.code,
        'evidence_required',
      );
      final d = b.openDispute(
        reporterId: renter,
        bookingId: id,
        description: 'Proyektor mati total',
        evidencePaths: ['a.jpg'],
      );
      expect(
        b.payouts.values.firstWhere((p) => p.bookingId == id).heldByDispute,
        isTrue,
      );
      b.respondDispute(
        partnerId: partner,
        disputeId: d.id,
        response: 'Sudah kami ganti',
        evidencePaths: [],
      );
      at(DateTime(2026, 12, 12, 12)); // payout tidak ready karena ditahan
      expect(
        b.payouts.values.firstWhere((p) => p.bookingId == id).status,
        PayoutStatus.held,
      );
      final net = b.booking(id).price.net;
      b.resolveDispute(
        adminId: admin,
        disputeId: d.id,
        outcome: DisputeOutcome.partialRefund,
        partialRefund: 100000,
      );
      final p = b.payouts.values.firstWhere((p) => p.bookingId == id);
      expect(p.net, net - 100000);
      expect(p.heldByDispute, isFalse);
      expect(
        b.cancellations.values
            .firstWhere((c) => c.bookingId == id)
            .refundAmount,
        100000,
      );
      expect(b.penaltyCount(partner), 1);
      b.tick();
      expect(b.payouts[p.id]!.status, PayoutStatus.ready);
    });

    test('laporan mitra hanya dicatat, tidak menahan dana', () {
      at(DateTime(2026, 12, 10, 9, 40));
      b.checkIn(partnerId: partner, code: b.booking(id).code);
      at(DateTime(2026, 12, 10, 11));
      final d = b.openDispute(
        reporterId: partner,
        bookingId: id,
        description: 'Tamu merusak kursi',
        evidencePaths: ['k.jpg'],
      );
      expect(
        b.payouts.values.firstWhere((p) => p.bookingId == id).heldByDispute,
        isFalse,
      );
      expect(
        fails(
          () => b.resolveDispute(
            adminId: admin,
            disputeId: d.id,
            outcome: DisputeOutcome.fullRefund,
          ),
        )?.code,
        'invalid_outcome',
      );
      b.resolveDispute(
        adminId: admin,
        disputeId: d.id,
        outcome: DisputeOutcome.warning,
      );
      expect(b.penaltyCount(partner), 0);
    });
  });

  group('reschedule', () {
    test('maks 1×, ruang & durasi sama, batas batal ikut jadwal baru', () {
      final id = create(days: 10, hour: 10);
      payFlow(id);
      final r = b.requestReschedule(
        renterId: renter,
        bookingId: id,
        newStartsAt: DateTime(2026, 12, 18, 14),
      );
      expect(r.newEndsAt, DateTime(2026, 12, 18, 16));
      b.respondReschedule(partnerId: partner, requestId: r.id, approve: true);
      final bk = b.booking(id);
      expect(bk.startsAt, DateTime(2026, 12, 18, 14));
      expect(bk.rescheduleCount, 1);
      expect(bk.cancelDeadline, DateTime(2026, 12, 17, 14));
      expect(
        fails(
          () => b.requestReschedule(
            renterId: renter,
            bookingId: id,
            newStartsAt: DateTime(2026, 12, 19, 14),
          ),
        )?.code,
        'reschedule_limit',
      );
    });

    test('mitra diam → lapsed, jadwal lama tetap, kuota tidak terpakai', () {
      final id = create(days: 10, hour: 10);
      payFlow(id);
      final r = b.requestReschedule(
        renterId: renter,
        bookingId: id,
        newStartsAt: DateTime(2026, 12, 18, 14),
      );
      at(now.add(const Duration(minutes: 61)));
      expect(b.reschedules[r.id]!.status, RescheduleStatus.lapsed);
      expect(b.booking(id).rescheduleCount, 0);
      expect(b.booking(id).startsAt, DateTime(2026, 12, 17, 10));
    });

    test('tidak bisa setelah batas batal / ke slot terisi', () {
      final id = create(days: 10, hour: 10);
      payFlow(id);
      final other = create(days: 11, hour: 14);
      b.respondBooking(partnerId: partner, bookingId: other, accept: true);
      expect(
        fails(
          () => b.requestReschedule(
            renterId: renter,
            bookingId: id,
            newStartsAt: DateTime(2026, 12, 18, 14),
          ),
        )?.code,
        'slot_taken',
      );
      at(DateTime(2026, 12, 16, 10, 1));
      expect(
        fails(
          () => b.requestReschedule(
            renterId: renter,
            bookingId: id,
            newStartsAt: DateTime(2026, 12, 18, 18),
          ),
        )?.code,
        'reschedule_closed',
      );
    });
  });

  test('kode unik tidak bentrok untuk total yang sama', () {
    final a = create(days: 10);
    final c = create(days: 11);
    b.respondBooking(partnerId: partner, bookingId: a, accept: true);
    b.respondBooking(partnerId: partner, bookingId: c, accept: true);
    expect(b.booking(a).uniqueCode, isNot(b.booking(c).uniqueCode));
  });

  test('notifikasi tandai dibaca', () {
    final n = b.notifications.values.firstWhere(
      (n) => n.recipientId == renter && n.isUnread,
    );
    b.markNotificationRead(n.id);
    expect(b.notifications[n.id]!.isUnread, isFalse);
  });

  test('verifikasi tempat oleh admin', () {
    final v = b.venues.values.firstWhere(
      (v) => v.verification == VerificationStatus.pending,
    );
    b.verifyVenue(adminId: admin, venueId: v.id, approve: true);
    expect(b.venues[v.id]!.verification, VerificationStatus.verified);
  });

  test('kebijakan SLA terbaca dari policy', () {
    expect(BookingPolicy.refundSlaHours, 48);
    expect(BookingPolicy.payoutAdminSlaHours, 24);
  });
}
