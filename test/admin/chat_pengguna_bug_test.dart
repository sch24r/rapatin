import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/chat_page.dart';
import 'package:rapatin/admin/pages/pengguna_page.dart';
import 'package:rapatin/core/di/service_locator.dart';

void main() {
  Future<AdminStore> boot(WidgetTester t, Widget page, Size ukuran) async {
    setupLocator(
      deps: AppDependencies.dummy(withQris: true, latency: Duration.zero),
    );
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    t.view.physicalSize = ukuran;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final store = AdminStore(deps.admin, segarkanTiap: null);
    addTearDown(store.dispose);
    await t.runAsync(store.muat);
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
    return store;
  }

  testWidgets('chat: pesan terkirim langsung tampil tanpa klik ulang thread', (
    t,
  ) async {
    await boot(t, const ChatPage(), const Size(1500, 1000));
    const teks = 'Balasan uji realtime';
    expect(find.text(teks), findsNothing);
    await t.enterText(find.byType(TextField), teks);
    await t.testTextInput.receiveAction(TextInputAction.send);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pumpAndSettle();
    expect(find.text(teks), findsOneWidget);
  });

  testWidgets('pengguna: filter tidak overflow di lebar sempit', (t) async {
    await boot(t, const PenggunaPage(), const Size(700, 900));
    expect(t.takeException(), isNull);
    expect(find.text('Disuspend'), findsOneWidget);
  });
}
