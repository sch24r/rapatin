import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/payment_settings_page.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/qris/qris_codec.dart';
import 'package:rapatin/data/dummy/seed_data.dart';

void main() {
  Future<void> boot({required bool withQris}) async {
    setupLocator(
      deps: AppDependencies.dummy(withQris: withQris, latency: Duration.zero),
    );
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
  }

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await store.muat();
    addTearDown(store.dispose);
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          theme: AdminTheme.light(),
          home: const Scaffold(body: PaymentSettingsPage()),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('panel riwayat rekening transfer keluar tampil', (t) async {
    await boot(withQris: true);
    await pump(t);
    await t.scrollUntilVisible(
      find.text('Riwayat rekening transfer keluar'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Riwayat rekening transfer keluar'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('tanpa QRIS: status belum ada, tempel teks valid lalu simpan', (
    t,
  ) async {
    await boot(withQris: false);
    await pump(t);
    expect(find.text('Belum ada'), findsOneWidget);

    await t.tap(find.text('Tempel teks'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, SeedData.sampleQris());
    await t.tap(find.text('Periksa teks'));
    await t.pumpAndSettle();
    expect(find.text('QRIS valid'), findsOneWidget);

    await t.tap(find.text('Simpan QRIS'));
    await t.pumpAndSettle();
    expect((await deps.settings.paymentSettings()).hasQris, isTrue);
    expect(find.text('Aktif'), findsOneWidget);
  });

  testWidgets('teks QRIS rusak ditolak dengan pesan', (t) async {
    await boot(withQris: false);
    await pump(t);
    await t.tap(find.text('Tempel teks'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '000201abc');
    await t.tap(find.text('Periksa teks'));
    await t.pumpAndSettle();
    expect(find.text('QRIS valid'), findsNothing);
    expect((await deps.settings.paymentSettings()).hasQris, isFalse);
  });

  testWidgets('hapus QRIS meminta konfirmasi', (t) async {
    await boot(withQris: true);
    await pump(t);
    expect(find.text('Aktif'), findsOneWidget);
    await t.tap(find.text('Hapus'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Hapus'));
    await t.pumpAndSettle();
    expect((await deps.settings.paymentSettings()).hasQris, isFalse);
  });

  /// QRIS statis valid dengan merchant lain (bukan QRIS seed).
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

  testWidgets('kandidat QRIS menggantikan pratinjau sebelum disimpan', (
    t,
  ) async {
    await boot(withQris: true);
    await pump(t);
    final aktif = (await deps.settings.paymentSettings()).qrisEmv;
    expect(find.text('QRIS aktif'), findsOneWidget);
    expect(find.text('RAPATIN COFFEE'), findsOneWidget);

    await t.tap(find.text('Tempel teks'));
    await t.pumpAndSettle();
    final baru = qrisLain();
    await t.enterText(find.byType(TextField).first, baru);
    await t.tap(find.text('Periksa teks'));
    await t.pumpAndSettle();

    // Pratinjau kini kandidat (satu QR, merchant & NMID baru); belum tersimpan.
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('Pratinjau QRIS baru'), findsOneWidget);
    expect(find.text('QRIS aktif'), findsNothing);
    expect(find.text('WARUNG BARU'), findsOneWidget);
    expect(find.text('NMID ID2026099999999'), findsOneWidget);
    expect(find.text('RAPATIN COFFEE'), findsNothing);
    expect((await deps.settings.paymentSettings()).qrisEmv, aktif);

    // Batal → kembali ke QRIS aktif.
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(find.text('QRIS aktif'), findsOneWidget);
    expect(find.text('RAPATIN COFFEE'), findsOneWidget);

    // Periksa lagi lalu Ganti QRIS → tersimpan dan jadi pratinjau aktif.
    await t.tap(find.text('Periksa teks'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ganti QRIS').last);
    await t.pumpAndSettle();
    // Peringatan ganti QRIS: konfirmasi dulu.
    expect(find.byKey(const Key('konfirmasi-ganti-qris')), findsOneWidget);
    await t.tap(find.text('Ganti').last);
    await t.pumpAndSettle();
    expect((await deps.settings.paymentSettings()).qrisEmv, baru);
    expect(find.text('QRIS aktif'), findsOneWidget);
    expect(find.text('WARUNG BARU'), findsOneWidget);
  });

  testWidgets(
    'rekening transfer keluar: tanpa saran nama merchant, tersimpan',
    (t) async {
      await boot(withQris: true);
      await pump(t);
      expect(find.textContaining('Pakai nama merchant'), findsNothing);
      await t.enterText(
        find.widgetWithText(TextField, 'Nama pemilik rekening'),
        'PT Rapatin Digital',
      );
      // pilih bank bila belum ada isinya
      await t.tap(find.byType(DropdownButtonFormField<String>).first);
      await t.pumpAndSettle();
      await t.tap(find.text('BCA').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Simpan rekening'));
      await t.pumpAndSettle();
      final a = (await deps.admin.load()).settings.disbursementAccount;
      expect(a?.accountName, 'PT Rapatin Digital');
      expect(a?.bank, 'BCA');
    },
  );

  testWidgets('transaksi di QRIS lama: muncul panel dan batal massal jalan', (
    t,
  ) async {
    await boot(withQris: true);
    final lama = (await deps.admin.load()).settings.qrisVersionId!;
    final sebelum = (await deps.admin.load()).bookings
        .where((b) => b.booking.qrisVersionId == lama)
        .length;
    expect(sebelum, greaterThan(0));
    await deps.admin.setQris(qrisLain());
    await pump(t);
    expect(find.text('Transaksi di QRIS lama'), findsOneWidget);
    await t.tap(find.text('Batalkan semua yang belum dibayar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'merchant tutup');
    await t.tap(find.text('Lanjut'));
    await t.pumpAndSettle();
    final sesudah = (await deps.admin.load()).bookings.where(
      (b) =>
          b.booking.qrisVersionId == lama &&
          b.booking.paidAmount == 0 &&
          (b.booking.status.name == 'awaitingPayment' ||
              b.booking.status.name == 'pendingConfirmation'),
    );
    expect(sesudah, isEmpty);
  });
}
