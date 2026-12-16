import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/booking_page.dart';
import 'package:rapatin/admin/pages/sengketa_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/qris/qris_codec.dart';
import 'package:rapatin/domain/enums.dart';

String qrisLain() {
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

void main() {
  Future<AdminStore> boot(WidgetTester t, Widget page) async {
    setupLocator(
      deps: AppDependencies.dummy(withQris: true, latency: Duration.zero),
    );
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await store.muat();
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1500, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    return store;
  }

  Future<void> tampil(WidgetTester t, AdminStore store, Widget page) async {
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          theme: AdminTheme.light(),
          home: Scaffold(body: page),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> isiAlasanLaluLanjut(WidgetTester t, String tombol) async {
    await t.enterText(find.byType(TextField).last, 'merchant tutup');
    await t.tap(find.text(tombol));
    await t.pumpAndSettle();
  }

  testWidgets('detail booking: pindahkan ke QRIS aktif memindahkan versinya', (
    t,
  ) async {
    final store = await boot(t, const SizedBox());
    final target = store.bookings.firstWhere(
      (b) => b.booking.status == BookingStatus.awaitingPayment,
    );
    final lama = target.booking.qrisVersionId;
    expect(lama, isNotNull);
    await deps.admin.setQris(qrisLain());
    await store.muat();
    expect(store.bisaPindahQris(target), isTrue);

    await tampil(t, store, BookingPage(kodeAwal: target.booking.code));
    await t.ensureVisible(find.text('Pindahkan ke QRIS aktif'));
    await t.tap(find.text('Pindahkan ke QRIS aktif'));
    await t.pumpAndSettle();
    await isiAlasanLaluLanjut(t, 'Pindahkan');

    final baru = store.bookings
        .firstWhere((b) => b.booking.id == target.booking.id)
        .booking
        .qrisVersionId;
    expect(baru, isNot(lama));
    expect(baru, store.qrisAktif!.id);
    // Sudah di QRIS aktif: tombol hilang.
    expect(find.text('Pindahkan ke QRIS aktif'), findsNothing);
  });

  testWidgets(
    'sengketa: ganti rugi belum dibayar bisa dipindah ke QRIS aktif',
    (t) async {
      final store = await boot(t, const SizedBox());
      final s = store.sengketa.firstWhere(
        (x) =>
            x.dispute.damagesAmount != null &&
            !x.dispute.damagesSettled &&
            x.dispute.damagesQrisVersionId != null,
      );
      final lama = s.dispute.damagesQrisVersionId;
      await deps.admin.setQris(qrisLain());
      await store.muat();

      await tampil(t, store, const SengketaPage());
      await t.tap(find.text('Selesai').first);
      await t.pumpAndSettle();
      await t.tap(find.textContaining(s.booking.booking.code).first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Pindahkan ke QRIS aktif'));
      await t.tap(find.text('Pindahkan ke QRIS aktif'));
      await t.pumpAndSettle();
      await isiAlasanLaluLanjut(t, 'Pindahkan');

      final d = store.sengketa
          .firstWhere((x) => x.dispute.id == s.dispute.id)
          .dispute;
      expect(d.damagesQrisVersionId, isNot(lama));
      expect(d.damagesQrisVersionId, store.qrisAktif!.id);
    },
  );
}
