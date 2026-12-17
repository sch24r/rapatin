import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/qris/qris_codec.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/widgets/payment_qr.dart';

String _qrisLain() {
  final body = [
    const Tlv('00', '01'),
    const Tlv('01', '11'),
    Tlv(
      '51',
      [
        const Tlv('00', 'ID.CO.QRIS.WWW'),
        const Tlv('02', 'ID2026099999999'),
        const Tlv('03', 'UMI'),
      ].map((t) => t.encode()).join(),
    ),
    const Tlv('52', '5812'),
    const Tlv('53', '360'),
    const Tlv('58', 'ID'),
    const Tlv('59', 'WARUNG BARU'),
    const Tlv('60', 'JAKARTA'),
    const Tlv('61', '10110'),
    const Tlv('62', '0703A01'),
  ].map((t) => t.encode()).join();
  final withTag = '${body}6304';
  return '$withTag${QrisCodec.crc16(withTag)}';
}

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
    setupLocator(
      deps: AppDependencies.dummy(withQris: true, latency: Duration.zero),
    );
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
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

    await t.runAsync(() => deps.admin.setQris(_qrisLain()));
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
    await t.runAsync(() => deps.admin.setQris(_qrisLain()));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
    expect(dilihat.last, 'WARUNG BARU');
    expect(awal, isNot('WARUNG BARU'));
  });
}
