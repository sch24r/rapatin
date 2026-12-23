import '../../domain/enums.dart';
import 'booking_policy.dart';
import 'business_clock.dart';

/// Rincian harga satu booking.
class PriceBreakdown {
  const PriceBreakdown({
    required this.roomFee,
    required this.minOrderTotal,
    required this.discount,
    this.voucherDiscount = 0,
    required this.uniqueCode,
  });

  final int roomFee;
  final int minOrderTotal;
  final int discount;

  /// Ditanggung Rapatin: mengurangi [total], bukan [gross].
  final int voucherDiscount;

  /// 0 sampai kode unik dibuat (saat booking diterima mitra).
  final int uniqueCode;

  int get serviceFee => BookingPolicy.serviceFee;

  /// Pendapatan kotor mitra.
  int get gross => roomFee + minOrderTotal - discount;

  /// Fee flat mitra, tak melebihi gross (booking kecil: net 0, bukan negatif).
  int get partnerFee => gross < BookingPolicy.partnerFee
      ? (gross < 0 ? 0 : gross)
      : BookingPolicy.partnerFee;

  /// Pendapatan bersih mitra (setelah fee flat).
  int get net => gross - partnerFee;

  /// Yang ditransfer penyewa. Kode unik mengurangi total.
  int get total => gross + serviceFee - voucherDiscount - uniqueCode;
}

enum RefundKind { none, renterStandard, full }

/// Hasil keputusan refund.
class RefundDecision {
  const RefundDecision(this.kind, this.amount);
  final RefundKind kind;
  final int amount;
  bool get refunds => amount > 0;
}

/// Hasil putusan sengketa: pembagian dana.
class DisputeSplit {
  const DisputeSplit({required this.refundToRenter, required this.payoutNet});
  final int refundToRenter;
  final int payoutNet;
}

/// Aturan bisnis murni: tanpa I/O, dipakai backend dummy, ViewModel, dan
/// diuji penuh. Cerminannya ada di RPC SQL (`supabase/migrations`).
abstract final class BookingRules {
  // ----- Slot -----

  /// Dua rentang bentrok bila saling tumpang tindih setelah jeda bersih-bersih.
  static bool slotsConflict(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    const buf = Duration(minutes: BookingPolicy.cleaningBufferMinutes);
    return aStart.isBefore(bEnd.add(buf)) && bStart.isBefore(aEnd.add(buf));
  }

  static bool isOnSlotGrid(DateTime t) =>
      t.minute % BookingPolicy.slotMinutes == 0 &&
      t.second == 0 &&
      t.millisecond == 0;

  /// Mengembalikan pesan galat, atau null bila rentang valid.
  static String? validateRange({
    required DateTime now,
    required DateTime startsAt,
    required DateTime endsAt,
    required int maxDurationHours,
  }) {
    if (!isOnSlotGrid(startsAt) || !isOnSlotGrid(endsAt)) {
      return 'Jam harus kelipatan 30 menit.';
    }
    final minutes = endsAt.difference(startsAt).inMinutes;
    if (minutes < BookingPolicy.minDurationMinutes) {
      return 'Durasi minimal 1 jam.';
    }
    if (minutes > maxDurationHours * 60) {
      return 'Durasi maksimal $maxDurationHours jam.';
    }
    if (startsAt.difference(now).inMinutes < BookingPolicy.minLeadMinutes) {
      return 'Booking minimal 3 jam sebelum acara.';
    }
    return null;
  }

  // ----- Deadline -----

  /// Batas respons mitra: 60 menit jam buka sejak booking dibuat.
  static DateTime responseDeadline(DateTime createdAt, BusinessHours venue) =>
      venue.addBusinessMinutes(
        createdAt,
        BookingPolicy.partnerResponseBusinessMinutes,
      );

  static DateTime responseReminderAt(DateTime createdAt, BusinessHours venue) =>
      venue.addBusinessMinutes(
        createdAt,
        BookingPolicy.partnerResponseReminderMinutes,
      );

  /// Batas bayar: 120 menit (30 bila acara hari yang sama dengan booking
  /// dibuat), tidak melewati jam mulai.
  static DateTime paymentDeadline({
    required DateTime acceptedAt,
    required DateTime createdAt,
    required DateTime startsAt,
  }) {
    final sameDay =
        startsAt.year == createdAt.year &&
        startsAt.month == createdAt.month &&
        startsAt.day == createdAt.day;
    final minutes = sameDay
        ? BookingPolicy.paymentWindowSameDayMinutes
        : BookingPolicy.paymentWindowMinutes;
    final d = acceptedAt.add(Duration(minutes: minutes));
    return d.isAfter(startsAt) ? startsAt : d;
  }

  /// Batas unggah ulang setelah bukti ditolak.
  static DateTime reuploadDeadline(DateTime rejectedAt) => rejectedAt.add(
    const Duration(minutes: BookingPolicy.reuploadWindowMinutes),
  );

  /// Target verifikasi admin: 30 menit jam kerja admin.
  static DateTime adminVerifyTarget(DateTime uploadedAt) => adminHours
      .addBusinessMinutes(uploadedAt, BookingPolicy.adminVerifyTargetMinutes);

  static const adminHours = BusinessHours(
    openMinute: BookingPolicy.adminOpenMinute,
    closeMinute: BookingPolicy.adminCloseMinute,
  );

  /// Batas pembatalan (H-1): 24 jam sebelum acara.
  static DateTime cancelDeadline(DateTime startsAt) => startsAt.subtract(
    const Duration(hours: BookingPolicy.cancelDeadlineHours),
  );

  static bool canRenterCancelWithRefund(DateTime now, DateTime startsAt) =>
      !now.isAfter(cancelDeadline(startsAt));

  static DateTime refundDeadline(DateTime requestedAt) =>
      requestedAt.add(const Duration(hours: BookingPolicy.refundSlaHours));

  static DateTime noShowAt(DateTime startsAt) => startsAt.add(
    const Duration(minutes: BookingPolicy.noShowToleranceMinutes),
  );

  static DateTime checkInOpensAt(DateTime startsAt) => startsAt.subtract(
    const Duration(minutes: BookingPolicy.checkInOpensBeforeMinutes),
  );

  static DateTime renterReminderAt(DateTime startsAt) => startsAt.subtract(
    const Duration(hours: BookingPolicy.renterReminderHours),
  );

  static DateTime partnerReminderAt(DateTime startsAt) => startsAt.subtract(
    const Duration(hours: BookingPolicy.partnerReminderHours),
  );

  // ----- Sengketa -----

  static bool isDisputeWindowOpen(
    DateTime now,
    DateTime startsAt,
    DateTime endsAt,
  ) =>
      !now.isBefore(startsAt) &&
      !now.isAfter(
        endsAt.add(
          const Duration(hours: BookingPolicy.disputeWindowAfterEndHours),
        ),
      );

  static DateTime disputeWindowEnd(DateTime endsAt) => endsAt.add(
    const Duration(hours: BookingPolicy.disputeWindowAfterEndHours),
  );

  static DateTime disputePartnerDeadline(DateTime openedAt) => openedAt.add(
    const Duration(hours: BookingPolicy.disputePartnerRespondHours),
  );

  static DateTime disputeAdminDeadline(DateTime openedAt) => openedAt.add(
    const Duration(hours: BookingPolicy.disputeAdminDecideHours),
  );

  /// Dana mitra siap dicairkan: H+1 setelah acara selesai.
  static DateTime payoutReadyAt(DateTime endsAt) =>
      endsAt.add(const Duration(hours: BookingPolicy.payoutReadyAfterEndHours));

  static DateTime payoutAdminDeadline(DateTime readyAt) =>
      readyAt.add(const Duration(hours: BookingPolicy.payoutAdminSlaHours));

  /// Pembagian dana setelah sengketa. [partialRefund] diambil dari bagian
  /// bersih mitra: payout = max(0, net − R), R ≤ net.
  static DisputeSplit splitDispute({
    required DisputeOutcome outcome,
    required PriceBreakdown price,
    int? partialRefund,
  }) {
    switch (outcome) {
      case DisputeOutcome.fullRefund:
        return DisputeSplit(refundToRenter: price.total, payoutNet: 0);
      case DisputeOutcome.partialRefund:
        final r = (partialRefund ?? 0).clamp(0, price.net);
        return DisputeSplit(refundToRenter: r, payoutNet: price.net - r);
      case DisputeOutcome.release ||
          DisputeOutcome.noted ||
          DisputeOutcome.warning ||
          DisputeOutcome.damages:
        return DisputeSplit(refundToRenter: 0, payoutNet: price.net);
    }
  }

  // ----- Refund -----

  /// Refund pembatalan oleh penyewa. Sebelum lunas tidak ada uang yang
  /// dibayar, jadi tidak ada refund. Setelah lunas: sebelum H-1 → total −
  /// biaya layanan; sesudahnya → hangus.
  ///
  /// [paidAmount] = nominal valid yang sudah masuk (null: lunas penuh bila
  /// [status] paid, selain itu 0). Pembayaran sebagian selalu bisa dibatalkan
  /// (booking belum terkonfirmasi, jadi tanpa batas H-1): refund = masuk −
  /// biaya layanan, minimal 0.
  static RefundDecision renterCancel({
    required BookingStatus status,
    required PriceBreakdown price,
    required DateTime now,
    required DateTime startsAt,
    int? paidAmount,
  }) {
    final paid = paidAmount ?? (status == BookingStatus.paid ? price.total : 0);
    if (paid <= 0) return const RefundDecision(RefundKind.none, 0);
    if (status == BookingStatus.paid &&
        !canRenterCancelWithRefund(now, startsAt)) {
      return const RefundDecision(RefundKind.none, 0);
    }
    final amount = paid - BookingPolicy.serviceFee;
    return RefundDecision(
      amount > 0 ? RefundKind.renterStandard : RefundKind.none,
      amount > 0 ? amount : 0,
    );
  }

  /// Mitra batal sepihak atau force majeure: 100% yang dibayar.
  static RefundDecision fullRefund({
    required BookingStatus status,
    required PriceBreakdown price,
    int? paidAmount,
  }) {
    final paid = paidAmount ?? (status == BookingStatus.paid ? price.total : 0);
    return paid > 0
        ? RefundDecision(RefundKind.full, paid)
        : const RefundDecision(RefundKind.none, 0);
  }

  // ----- Pendapatan Rapatin -----

  /// Pendapatan Rapatin dari satu booking.
  static int rapatinRevenue({
    required BookingStatus status,
    required PriceBreakdown price,
    RefundKind refund = RefundKind.none,
    bool cancelledAfterDeadline = false,
  }) {
    switch (status) {
      case BookingStatus.completed || BookingStatus.noShow:
        return refund == RefundKind.full
            ? 0
            : BookingPolicy.serviceFee +
                  BookingPolicy.partnerFee -
                  price.uniqueCode -
                  price.voucherDiscount;
      case BookingStatus.cancelled:
        if (refund == RefundKind.renterStandard) {
          return BookingPolicy.serviceFee;
        }
        if (refund == RefundKind.full) return 0;
        // batal lewat batas: dana hangus ke mitra, Rapatin tetap dapat fee
        return cancelledAfterDeadline
            ? BookingPolicy.serviceFee +
                  BookingPolicy.partnerFee -
                  price.uniqueCode -
                  price.voucherDiscount
            : 0;
      case BookingStatus.paid:
        return BookingPolicy.serviceFee +
            BookingPolicy.partnerFee -
            price.uniqueCode -
            price.voucherDiscount;
      default:
        return 0;
    }
  }

  // ----- Kode unik -----

  /// Pilih kode 1–999 yang belum dipakai [taken] (kode unik booking belum
  /// lunas dengan total dasar yang sama). [seed] memudahkan test.
  static int pickUniqueCode(Set<int> taken, int seed) {
    for (var i = 0; i < 999; i++) {
      final c = ((seed + i) % 999) + 1;
      if (!taken.contains(c)) return c;
    }
    throw StateError('Kode unik habis.');
  }

  // ----- State machine -----

  static const _transitions = <BookingStatus, Set<BookingStatus>>{
    BookingStatus.pendingConfirmation: {
      BookingStatus.awaitingPayment,
      BookingStatus.rejected,
      BookingStatus.expired,
      BookingStatus.cancelled,
    },
    BookingStatus.awaitingPayment: {
      BookingStatus.awaitingVerification,
      BookingStatus.expired,
      BookingStatus.cancelled,
    },
    BookingStatus.awaitingVerification: {
      BookingStatus.paid,
      BookingStatus.partiallyPaid,
      BookingStatus.awaitingPayment,
      BookingStatus.expired,
      BookingStatus.cancelled,
    },
    BookingStatus.partiallyPaid: {
      BookingStatus.awaitingVerification,
      BookingStatus.paid,
      BookingStatus.cancelled,
    },
    BookingStatus.paid: {
      BookingStatus.completed,
      BookingStatus.noShow,
      BookingStatus.cancelled,
    },
  };

  static bool canTransition(BookingStatus from, BookingStatus to) =>
      _transitions[from]?.contains(to) ?? false;
}
