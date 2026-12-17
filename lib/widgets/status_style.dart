import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../domain/booking.dart';
import '../domain/enums.dart';

/// Warna & label status booking untuk UI. Booking batal yang uangnya
/// dikembalikan tampil sebagai "Refund diproses/selesai".
class StatusStyle {
  const StatusStyle(this.label, this.fg, this.bg);
  final String label;
  final Color fg;
  final Color bg;

  static StatusStyle of(BookingStatus s) => switch (s) {
    BookingStatus.pendingConfirmation ||
    BookingStatus.awaitingPayment ||
    BookingStatus.partiallyPaid => StatusStyle(
      s.label,
      AppColors.warning,
      AppColors.warningSoft,
    ),
    BookingStatus.awaitingVerification => StatusStyle(
      s.label,
      AppColors.primary,
      AppColors.primarySoft,
    ),
    BookingStatus.paid => StatusStyle(
      s.label,
      AppColors.success,
      AppColors.successSoft,
    ),
    BookingStatus.completed || BookingStatus.expired => StatusStyle(
      s.label,
      AppColors.textMuted,
      AppColors.neutralSoft,
    ),
    BookingStatus.rejected || BookingStatus.cancelled || BookingStatus.noShow =>
      StatusStyle(s.label, AppColors.danger, AppColors.dangerSoft),
  };

  static StatusStyle ofView(BookingView v) {
    final c = v.cancellation;
    if (v.status == BookingStatus.cancelled && c != null && c.hasRefund) {
      return c.status == RefundStatus.done
          ? const StatusStyle(
              'Refund selesai',
              AppColors.success,
              AppColors.successSoft,
            )
          : const StatusStyle(
              'Refund diproses',
              AppColors.warning,
              AppColors.warningSoft,
            );
    }
    return of(v.status);
  }

  /// Status booking dari sudut pandang mitra: warna mengikuti arti bagi
  /// mitra. Cokelat solid = perlu tindakannya; kuning = menunggu pihak lain
  /// (atau ada kejadian); hijau = uang masuk; abu = tidak ada uang dan tak
  /// ada masalah. Merah dicadangkan untuk masalah nyata (sengketa, penalti).
  static StatusStyle ofPartner(BookingView v) => switch (v.status) {
    BookingStatus.pendingConfirmation => StatusStyle(
      v.status.label,
      AppColors.onPrimary,
      AppColors.primary,
    ),
    BookingStatus.awaitingPayment ||
    BookingStatus.awaitingVerification ||
    BookingStatus.partiallyPaid ||
    BookingStatus.noShow => StatusStyle(
      v.status.label,
      AppColors.warning,
      AppColors.warningSoft,
    ),
    BookingStatus.paid || BookingStatus.completed => StatusStyle(
      v.status.label,
      AppColors.success,
      AppColors.successSoft,
    ),
    BookingStatus.rejected ||
    BookingStatus.cancelled ||
    BookingStatus.expired => StatusStyle(
      ofView(v).label,
      AppColors.textMuted,
      AppColors.neutralSoft,
    ),
  };
}
