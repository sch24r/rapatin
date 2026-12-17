import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/theme/app_colors.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/partner_data.dart';
import 'package:rapatin/widgets/status_style.dart';

/// Warna status booking di sisi mitra: arti bagi mitra, merah tak dipakai.
void main() {
  test('ofPartner: tindakan, menunggu, uang masuk, tak ada uang', () async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    await deps.auth.signIn(
      email: 'mitra1@rapatin.id',
      password: 'rapatin-demo',
    );
    await partnerData.refresh();
    final dasar = partnerData.bookings.first;
    StatusStyle gaya(BookingStatus s) => StatusStyle.ofPartner(
      dasar.copyWith(
        booking: dasar.booking.copyWith(status: s),
        cancellation: null,
      ),
    );

    expect(gaya(BookingStatus.pendingConfirmation).bg, AppColors.primary);
    for (final s in [
      BookingStatus.awaitingPayment,
      BookingStatus.awaitingVerification,
      BookingStatus.partiallyPaid,
      BookingStatus.noShow,
    ]) {
      expect(gaya(s).fg, AppColors.warning, reason: '$s');
    }
    for (final s in [BookingStatus.paid, BookingStatus.completed]) {
      expect(gaya(s).fg, AppColors.success, reason: '$s');
    }
    for (final s in [
      BookingStatus.rejected,
      BookingStatus.cancelled,
      BookingStatus.expired,
    ]) {
      expect(gaya(s).fg, AppColors.textMuted, reason: '$s');
    }
    for (final s in BookingStatus.values) {
      expect(gaya(s).fg, isNot(AppColors.danger), reason: '$s');
    }
  });
}
