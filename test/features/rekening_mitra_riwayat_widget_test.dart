import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/features/mitra/mitra_rekening_screen.dart';
import 'package:rapatin/features/mitra/partner_data.dart';

/// Layar Rekening mitra memuat linimasa riwayat rekening.
void main() {
  testWidgets('riwayat rekening: penggantian tampil sebagai kartu', (t) async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    await t.runAsync(() async {
      await deps.auth.signIn(
        email: 'mitra1@rapatin.id',
        password: 'rapatin-demo',
      );
      await partnerData.refresh();
      await deps.auth.updatePayoutAccount(
        const BankAccount(
          bank: 'BNI',
          accountNumber: '1234567890',
          accountName: 'Mitra Baru',
        ),
      );
    });
    t.view.physicalSize = const Size(900, 3000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: MitraRekeningScreen()));
    await t.pump(const Duration(milliseconds: 300));
    await t.scrollUntilVisible(
      find.text('Riwayat rekening'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Kamu mengganti rekening'), findsOneWidget);
    expect(find.textContaining('BNI ••7890'), findsWidgets);
  });

  testWidgets('riwayat rekening menyegarkan diri saat rekening diganti', (
    t,
  ) async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    await t.runAsync(() async {
      await deps.auth.signIn(
        email: 'mitra1@rapatin.id',
        password: 'rapatin-demo',
      );
      await partnerData.refresh();
    });
    t.view.physicalSize = const Size(900, 3000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: MitraRekeningScreen()));
    await t.pump(const Duration(milliseconds: 300));
    await t.scrollUntilVisible(
      find.text('Riwayat rekening'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kamu mengganti rekening'), findsNothing);
    // Diganti dari luar layar (mis. perangkat lain): kartu muncul sendiri.
    await t.runAsync(
      () => deps.auth.updatePayoutAccount(
        const BankAccount(
          bank: 'BNI',
          accountNumber: '1234567890',
          accountName: 'Mitra Baru',
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    await t.scrollUntilVisible(
      find.text('Kamu mengganti rekening'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kamu mengganti rekening'), findsOneWidget);
  });
}
