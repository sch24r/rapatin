import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/pages/booking_page.dart';
import 'package:rapatin/admin/pages/sengketa_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/enums.dart';

import '../helpers/qris_fixture.dart';
import '../helpers/screen_harness.dart';

void main() {
  Future<AdminStore> boot(WidgetTester t) {
    setupDummy();
    return bootAdmin(t, ukuran: const Size(1500, 1200), lewatRunAsync: false);
  }

  Future<void> tampil(WidgetTester t, AdminStore store, Widget page) async {
    await t.pumpWidget(adminApp(store, page));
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
    final store = await boot(t);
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
      final store = await boot(t);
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
