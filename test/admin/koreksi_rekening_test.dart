import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/admin/admin_widgets.dart' show InkButton;
import 'package:rapatin/admin/koreksi_rekening.dart';
import 'package:rapatin/domain/account.dart';

import '../helpers/screen_harness.dart';

void main() {
  testWidgets('tanpa thread bukti: pesan arahan dan tombol Simpan mati', (
    t,
  ) async {
    setupDummy();
    final store = await bootAdmin(
      t,
      ukuran: const Size(1400, 1600),
      lewatRunAsync: false,
    );
    await t.pumpWidget(
      adminApp(
        store,
        KoreksiRekening(
          kind: RecipientKind.payout,
          itemId: 'tidak-ada',
          ownerId: 'pemilik-tanpa-thread',
          sejak: DateTime(2026),
          lama: null,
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
