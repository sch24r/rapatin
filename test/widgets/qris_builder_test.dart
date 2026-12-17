import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/widgets/payment_qr.dart';

import '../helpers/qris_fixture.dart';
import '../helpers/screen_harness.dart';

/// QRIS terkunci per transaksi: pengaturan baru tak mengubahnya, hanya
/// pemindahan oleh admin; QRIS aktif (tanpa id) mengikuti pengaturan.
void main() {
  late List<String?> dilihat;
  Widget host({String? bookingId}) => MaterialApp(
    home: QrisBuilder(
      bookingId: bookingId,
      builder: (context, snap) {
        dilihat.add(snap.data?.payeeName);
        return const SizedBox();
      },
    ),
  );

  setUp(() async {
    dilihat = [];
    setupDummy();
    await masuk(kEmailAdmin);
  });

  testWidgets('booking: QRIS terkunci; berubah hanya saat admin memindahkan', (
    t,
  ) async {
    final store = AdminStore(deps.admin, segarkanTiap: null);
    addTearDown(store.dispose);
    await t.runAsync(store.muat);
    final id = store.bookings
        .firstWhere((b) => b.booking.status == BookingStatus.awaitingPayment)
        .booking
        .id;
    await t.pumpWidget(host(bookingId: id));
    await t.pump(const Duration(milliseconds: 50));
    final awal = dilihat.last;
    expect(awal, isNotNull);

    await t.runAsync(() => deps.admin.setQris(qrisLain()));
    await t.pump(const Duration(milliseconds: 100));
    expect(dilihat.last, awal, reason: 'QRIS baru tak menyentuh booking lama');

    await t.runAsync(() => deps.admin.moveBookingQris(id, 'merchant tutup'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
    expect(
      dilihat.last,
      'WARUNG BARU',
      reason: 'dipindah admin → ikut berubah',
    );
  });

  testWidgets('tanpa id: QRIS aktif mengikuti pengaturan', (t) async {
    await t.pumpWidget(host());
    await t.pump(const Duration(milliseconds: 50));
    final awal = dilihat.last;
    await t.runAsync(() => deps.admin.setQris(qrisLain()));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
    expect(dilihat.last, 'WARUNG BARU');
    expect(awal, isNot('WARUNG BARU'));
  });
}
