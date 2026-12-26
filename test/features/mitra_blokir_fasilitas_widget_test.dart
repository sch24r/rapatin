import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/venue.dart';
import 'package:rapatin/features/mitra/mitra_booking_screens.dart';
import 'package:rapatin/features/mitra/mitra_detail_tempat_screen.dart';
import 'package:rapatin/features/mitra/partner_data.dart';
import 'package:rapatin/widgets/common.dart';

import '../helpers/screen_harness.dart';

/// Kartu slot diblokir dan fasilitas tempat yang diturunkan dari ruang.
void main() {
  setUp(setupDummy);

  testWidgets(
    'slot diblokir tampil sebagai kartu, tombol buka blokir menghapus',
    (t) async {
      await masukMitra(t);
      setLayar(t, 900, 2400, dpr: 2);
      final v = partnerData.venue!;
      final esok = DateTime.now().add(const Duration(days: 1));
      await t.runAsync(() async {
        for (final alasan in ['Renovasi', 'Acara internal']) {
          await deps.venues.addBlock(
            SlotBlock(
              id: '',
              roomId: v.rooms.first.id,
              startsAt: DateTime(esok.year, esok.month, esok.day, 9),
              endsAt: DateTime(esok.year, esok.month, esok.day, 11),
              reason: alasan,
            ),
          );
        }
        await partnerData.refresh();
      });
      await t.pumpWidget(MaterialApp(home: Scaffold(body: JadwalTab())));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(
        find.textContaining('Renovasi'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.scrollUntilVisible(
        find.textContaining('Acara internal'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Slot diblokir'), findsOneWidget);
      expect(find.byTooltip('Buka blokir'), findsNWidgets(2));
      expect(
        find.ancestor(
          of: find.textContaining('Renovasi'),
          matching: find.byType(AppCard),
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);

      await t.tap(find.byTooltip('Buka blokir').first);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Buka blokir').last);
      await tungguNyata(t);
      await t.pump(const Duration(milliseconds: 300));
      await t.runAsync(() => partnerData.refresh());
      await t.pump(const Duration(milliseconds: 300));
      expect(partnerData.blocks.length, 1);
    },
  );

  testWidgets('detail tempat: fasilitas baca-saja, tanpa pilihan fasilitas', (
    t,
  ) async {
    await masukMitra(t);
    setLayar(t, 900, 2400, dpr: 2);
    final v = partnerData.venue!;
    expect(v.roomFacilities, isNotEmpty);
    await t.pumpWidget(const MaterialApp(home: MitraDetailTempatScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(FacilityChip), findsNWidgets(v.roomFacilities.length));
    // FilterChip tinggal 7 hari tutup; tidak ada lagi chip fasilitas.
    expect(find.byType(FilterChip), findsNWidgets(7));
    expect(find.textContaining('Otomatis dari fasilitas'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
