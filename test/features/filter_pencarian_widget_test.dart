import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/data/filter_pencarian.dart';
import 'package:rapatin/features/penyewa/penyewa_shell.dart';
import 'package:rapatin/features/penyewa/renter_data.dart';

import '../helpers/screen_harness.dart';

/// Filter pencarian harus bisa dimatikan sampai semua tempat terlihat.
void main() {
  setUp(() {
    resetRenterData();
    setupDummy();
  });

  Future<int> muat(WidgetTester t) async {
    await t.runAsync(() async {
      await masuk(kEmailPenyewa);
      await renterData.refresh();
    });
    return renterData.venues.length;
  }

  Future<ValueNotifier<FilterPencarian>> bukaCari(
    WidgetTester t,
    FilterPencarian awal,
  ) async {
    abaikanOverflow();
    setLayar(t, 430, 932);
    final filter = ValueNotifier(awal);
    final chip = ValueNotifier('Semua');
    addTearDown(filter.dispose);
    addTearDown(chip.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CariTab(filter: filter, chip: chip),
        ),
      ),
    );
    await t.pump();
    return filter;
  }

  testWidgets('tanpa filter, semua tempat tampil', (t) async {
    final total = await muat(t);
    expect(total, greaterThan(0));
    const kosong = FilterPencarian();
    expect(kosong.jumlahAktif, 0);
    expect(kosong.saring(renterData.venues), hasLength(total));

    await bukaCari(t, kosong);
    expect(find.text('$total tempat'), findsOneWidget);
    expect(find.text('Hapus filter'), findsNothing);
  });

  testWidgets('Hapus filter mengembalikan semua tempat', (t) async {
    final total = await muat(t);
    final filter = await bukaCari(
      t,
      const FilterPencarian(orang: 100, waktu: WaktuRapat.malam),
    );
    expect(filter.value.jumlahAktif, 2);
    expect(filter.value.saring(renterData.venues).length, lessThan(total));

    await t.tap(find.text('Hapus filter'));
    await t.pump();
    expect(find.text('$total tempat'), findsOneWidget);
  });

  testWidgets('Reset di sheet mematikan semua filter', (t) async {
    final total = await muat(t);
    final filter = await bukaCari(
      t,
      FilterPencarian(orang: 25, tanggal: DateTime(2030, 1, 7)),
    );
    await t.tap(find.byTooltip('Filter · 2 aktif'));
    await t.pumpAndSettle();
    await t.tap(find.text('Reset'));
    await t.pump();
    await t.tap(find.text('Tampilkan $total tempat'));
    await t.pumpAndSettle();
    expect(filter.value.jumlahAktif, 0);
    expect(find.text('$total tempat'), findsOneWidget);
  });

  testWidgets('label budget: min sama dengan maks cukup sekali', (t) async {
    await muat(t);
    await bukaCari(
      t,
      const FilterPencarian(minOrderMin: 30000, minOrderMaks: 30000),
    );
    await t.tap(find.byTooltip('Filter · 1 aktif'));
    await t.pumpAndSettle();
    expect(find.text('Rp30rb'), findsOneWidget);

    final atas = FilterPencarian.batasAtasOrder.toDouble();
    t.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(
      RangeValues(atas, atas),
    );
    await t.pump();
    expect(find.text('Rp50rb+'), findsOneWidget);
  });
}
