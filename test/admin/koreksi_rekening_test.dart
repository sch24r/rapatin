import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/admin_widgets.dart' show InkButton;
import 'package:rapatin/admin/koreksi_rekening.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/account.dart';

void main() {
  testWidgets('tanpa thread bukti: pesan arahan dan tombol Simpan mati', (
    t,
  ) async {
    setupLocator(
      deps: AppDependencies.dummy(withQris: true, latency: Duration.zero),
    );
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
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
          home: Scaffold(
            body: KoreksiRekening(
              kind: RecipientKind.payout,
              itemId: 'tidak-ada',
              ownerId: 'pemilik-tanpa-thread',
              sejak: DateTime(2026),
              lama: null,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Koreksi rekening'));
    await t.pumpAndSettle();
    expect(find.textContaining('Belum ada pesan dari pemilik'), findsOneWidget);
    final simpan = t.widget<InkButton>(
      find.widgetWithText(InkButton, 'Simpan'),
    );
    expect(simpan.onPressed, isNull);
  });
}
