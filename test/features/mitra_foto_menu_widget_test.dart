import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/features/mitra/mitra_tempat_screens.dart';
import 'package:rapatin/features/mitra/partner_data.dart';

import '../helpers/screen_harness.dart';

/// Bukti layar foto tempat dan menu mitra: aksi hapus terlihat, bukan tersembunyi.
void main() {
  setUp(setupDummy);

  testWidgets('foto tempat: Sampul, hapus terlihat, hapus sampai kosong', (
    t,
  ) async {
    await masukMitra(t);
    setLayar(t, 900, 1600, dpr: 2);
    await t.pumpWidget(const MaterialApp(home: MitraFotoTempatScreen()));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Sampul'), findsOneWidget);
    expect(find.byTooltip('Hapus foto'), findsWidgets);

    final jumlah = partnerData.venue!.photos.length;
    // hapus semua foto satu per satu lewat tombol yang terlihat
    for (var i = 0; i < jumlah; i++) {
      await t.tap(find.byTooltip('Hapus foto').first);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Hapus').last);
      await tungguNyata(t);
      await t.pump(const Duration(milliseconds: 300));
      await t.runAsync(() => partnerData.refresh());
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(partnerData.venue!.photos, isEmpty);
    expect(find.text('Belum ada foto'), findsOneWidget);
  });

  testWidgets('menu: kartu bersih tanpa tombol luar; hapus ada di layar ubah', (
    t,
  ) async {
    await masukMitra(t);
    setLayar(t, 900, 2400, dpr: 2);
    await t.pumpWidget(const MaterialApp(home: MitraMenuPaketScreen()));
    await t.pump(const Duration(milliseconds: 200));
    expect(partnerData.venue!.menu, isNotEmpty);
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);

    await t.tap(find.byType(GestureDetector).first);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    await t.dragUntilVisible(
      find.text('Hapus menu'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    expect(find.text('Hapus menu'), findsOneWidget);
  });
}
