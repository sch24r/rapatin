import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/pages/chat_page.dart';
import 'package:rapatin/admin/pages/pengguna_page.dart';

import '../helpers/screen_harness.dart';

void main() {
  Future<AdminStore> boot(WidgetTester t, Widget page, Size ukuran) async {
    setupDummy();
    final store = await bootAdmin(t, ukuran: ukuran);
    await t.pumpWidget(adminApp(store, page));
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
