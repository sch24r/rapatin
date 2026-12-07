import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/policy/booking_policy.dart';
import 'package:rapatin/core/policy/booking_rules.dart';
import 'package:rapatin/core/policy/business_clock.dart';
import 'package:rapatin/domain/enums.dart';

const cafe = BusinessHours(openMinute: 10 * 60, closeMinute: 22 * 60);
const priceA = PriceBreakdown(
  roomFee: 300000,
  minOrderTotal: 600000,
  discount: 30000,
  uniqueCode: 427,
);

void main() {
  group('BusinessHours', () {
    test('respons di jam buka: +60 menit', () {
      expect(
        cafe.addBusinessMinutes(DateTime(2026, 12, 7, 11, 0), 60),
        DateTime(2026, 12, 7, 12, 0),
      );
    });
    test('malam saat tutup: lanjut besok pagi saat buka', () {
      expect(
        cafe.addBusinessMinutes(DateTime(2026, 12, 7, 23, 30), 60),
        DateTime(2026, 12, 8, 11, 0),
      );
    });
    test('sebelum buka: hitung mulai jam buka', () {
      expect(
        cafe.addBusinessMinutes(DateTime(2026, 12, 7, 7, 0), 60),
        DateTime(2026, 12, 7, 11, 0),
      );
    });
    test('melewati jam tutup: sisa lanjut besok', () {
      expect(
        cafe.addBusinessMinutes(DateTime(2026, 12, 7, 21, 30), 60),
        DateTime(2026, 12, 8, 10, 30),
      );
    });
    test('hari libur dilewati', () {
      const h = BusinessHours(
        openMinute: 600,
        closeMinute: 1320,
        closedWeekdays: {1}, // Senin
      );
      // 2026-12-06 Minggu 21.30 + 60 → sisa 30 menit; Senin libur → Selasa 10.30
      expect(
        h.addBusinessMinutes(DateTime(2026, 12, 6, 21, 30), 60),
        DateTime(2026, 12, 8, 10, 30),
      );
    });
    test('businessMinutesBetween', () {
      expect(
        cafe.businessMinutesBetween(
          DateTime(2026, 12, 7, 21, 0),
          DateTime(2026, 12, 8, 11, 0),
        ),
        120,
      );
    });
  });

  group('deadline', () {
    final created = DateTime(2026, 12, 7, 10, 0);
    final accepted = DateTime(2026, 12, 7, 10, 20);
    test('bayar 120 menit untuk hari lain', () {
      expect(
        BookingRules.paymentDeadline(
          acceptedAt: accepted,
          createdAt: created,
          startsAt: DateTime(2026, 12, 9, 14),
        ),
        DateTime(2026, 12, 7, 12, 20),
      );
    });
    test('bayar 30 menit untuk hari yang sama', () {
      expect(
        BookingRules.paymentDeadline(
          acceptedAt: accepted,
          createdAt: created,
          startsAt: DateTime(2026, 12, 7, 15),
        ),
        DateTime(2026, 12, 7, 10, 50),
      );
    });
    test('tidak melewati jam mulai', () {
      expect(
        BookingRules.paymentDeadline(
          acceptedAt: accepted,
          createdAt: created,
          startsAt: DateTime(2026, 12, 7, 10, 40),
        ),
        DateTime(2026, 12, 7, 10, 40),
      );
    });
    test('verifikasi admin di luar jam kerja lanjut pagi', () {
      expect(
        BookingRules.adminVerifyTarget(DateTime(2026, 12, 7, 19, 50)),
        DateTime(2026, 12, 8, 8, 20),
      );
    });
  });

  group('slot', () {
    final s = DateTime(2026, 12, 10, 10);
    final e = DateTime(2026, 12, 10, 12);
    test('jeda 30 menit: 12.00 bentrok, 12.30 aman', () {
      expect(
        BookingRules.slotsConflict(
          s,
          e,
          DateTime(2026, 12, 10, 12),
          DateTime(2026, 12, 10, 14),
        ),
        isTrue,
      );
      expect(
        BookingRules.slotsConflict(
          s,
          e,
          DateTime(2026, 12, 10, 12, 30),
          DateTime(2026, 12, 10, 14),
        ),
        isFalse,
      );
    });
    test('validateRange', () {
      final now = DateTime(2026, 12, 10, 6);
      String? v(DateTime a, DateTime b) => BookingRules.validateRange(
        now: now,
        startsAt: a,
        endsAt: b,
        maxDurationHours: 3,
      );
      expect(v(s, e), isNull);
      expect(v(DateTime(2026, 12, 10, 10, 15), e), isNotNull);
      expect(v(s, DateTime(2026, 12, 10, 10, 30)), contains('minimal 1 jam'));
      expect(v(s, DateTime(2026, 12, 10, 14)), contains('maksimal'));
      expect(
        v(DateTime(2026, 12, 10, 8), DateTime(2026, 12, 10, 10)),
        contains('3 jam'),
      );
    });
  });

  group('refund', () {
    final starts = DateTime(2026, 12, 12, 10);
    test('batas tepat H-1 masih refund', () {
      final d = BookingRules.renterCancel(
        status: BookingStatus.paid,
        price: priceA,
        now: DateTime(2026, 12, 11, 10),
        startsAt: starts,
      );
      expect(d.kind, RefundKind.renterStandard);
      expect(d.amount, priceA.total - 3000);
    });
    test('1 menit lewat H-1 hangus', () {
      final d = BookingRules.renterCancel(
        status: BookingStatus.paid,
        price: priceA,
        now: DateTime(2026, 12, 11, 10, 1),
        startsAt: starts,
      );
      expect(d.refunds, isFalse);
    });
    test('sebelum lunas tidak ada uang', () {
      final d = BookingRules.renterCancel(
        status: BookingStatus.awaitingPayment,
        price: priceA,
        now: DateTime(2026, 12, 7),
        startsAt: starts,
      );
      expect(d.refunds, isFalse);
    });
    test('mitra batal / force majeure 100%', () {
      expect(
        BookingRules.fullRefund(
          status: BookingStatus.paid,
          price: priceA,
        ).amount,
        priceA.total,
      );
    });
  });

  group('harga', () {
    test('total, kotor, bersih', () {
      expect(priceA.gross, 870000);
      expect(priceA.net, 850000);
      expect(priceA.total, 870000 + 3000 - 427);
    });
    test('kode unik menghindari yang dipakai', () {
      expect(BookingRules.pickUniqueCode({5, 6}, 4), 7);
    });
  });

  group('sengketa & payout', () {
    test('jendela laporan', () {
      final s = DateTime(2026, 12, 12, 10);
      final e = DateTime(2026, 12, 12, 12);
      expect(
        BookingRules.isDisputeWindowOpen(DateTime(2026, 12, 12, 9), s, e),
        isFalse,
      );
      expect(
        BookingRules.isDisputeWindowOpen(DateTime(2026, 12, 12, 10), s, e),
        isTrue,
      );
      expect(
        BookingRules.isDisputeWindowOpen(DateTime(2026, 12, 13, 12), s, e),
        isTrue,
      );
      expect(
        BookingRules.isDisputeWindowOpen(DateTime(2026, 12, 13, 12, 1), s, e),
        isFalse,
      );
    });
    test('pembagian dana', () {
      final full = BookingRules.splitDispute(
        outcome: DisputeOutcome.fullRefund,
        price: priceA,
      );
      expect(full.refundToRenter, priceA.total);
      expect(full.payoutNet, 0);
      final part = BookingRules.splitDispute(
        outcome: DisputeOutcome.partialRefund,
        price: priceA,
        partialRefund: 100000,
      );
      expect(part.payoutNet, priceA.net - 100000);
      final over = BookingRules.splitDispute(
        outcome: DisputeOutcome.partialRefund,
        price: priceA,
        partialRefund: 9999999,
      );
      expect(over.payoutNet, 0);
      expect(over.refundToRenter, priceA.net);
    });
    test('payout siap H+1, SLA admin 24 jam', () {
      final e = DateTime(2026, 12, 12, 12);
      expect(BookingRules.payoutReadyAt(e), DateTime(2026, 12, 13, 12));
      expect(
        BookingRules.payoutAdminDeadline(BookingRules.payoutReadyAt(e)),
        DateTime(2026, 12, 14, 12),
      );
    });
    test('no-show 30 menit & pengingat', () {
      final s = DateTime(2026, 12, 12, 10);
      expect(BookingRules.noShowAt(s), DateTime(2026, 12, 12, 10, 30));
      expect(BookingRules.partnerReminderAt(s), DateTime(2026, 12, 12, 8));
      expect(BookingRules.renterReminderAt(s), DateTime(2026, 12, 11, 10));
    });
  });

  group('pendapatan Rapatin', () {
    test('selesai = fee layanan + fee mitra − kode unik', () {
      expect(
        BookingRules.rapatinRevenue(
          status: BookingStatus.completed,
          price: priceA,
        ),
        3000 + 20000 - 427,
      );
    });
    test('batal ≤ H-1 hanya biaya layanan; mitra batal 0', () {
      expect(
        BookingRules.rapatinRevenue(
          status: BookingStatus.cancelled,
          price: priceA,
          refund: RefundKind.renterStandard,
        ),
        3000,
      );
      expect(
        BookingRules.rapatinRevenue(
          status: BookingStatus.cancelled,
          price: priceA,
          refund: RefundKind.full,
        ),
        0,
      );
    });
  });

  group('state machine', () {
    test('transisi sah dan terlarang', () {
      expect(
        BookingRules.canTransition(
          BookingStatus.pendingConfirmation,
          BookingStatus.awaitingPayment,
        ),
        isTrue,
      );
      expect(
        BookingRules.canTransition(BookingStatus.paid, BookingStatus.expired),
        isFalse,
      );
      expect(
        BookingRules.canTransition(BookingStatus.completed, BookingStatus.paid),
        isFalse,
      );
    });
  });

  test('copy kebijakan memuat angka policy', () {
    expect(BookingPolicy.copy.cancelPolicy, contains('H-1'));
    expect(BookingPolicy.copy.refundPolicy, contains('2 hari'));
  });
}
