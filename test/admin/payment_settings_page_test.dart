import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/payment_settings_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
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
}
