import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/core/theme/app_theme.dart';
import 'package:rapatin/features/mitra/partner_data.dart';
import 'package:rapatin/widgets/common.dart';

import '../helpers/screen_harness.dart';

/// Riwayat pencairan: tiap pencairan kartu sendiri dan bisa diketuk.
void main() {
  testWidgets('kartu pencairan terpisah dan membuka booking-nya', (t) async {
    abaikanOverflow();
    setupDummy();
    await masukMitra(t);
    expect(partnerData.payouts, isNotEmpty);
    final router = buildAppRouter();
    addTearDown(router.dispose);
    setLayar(t, 900, 4000, dpr: 2);
    await t.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    router.go(Routes.mitraPendapatan);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    final kartu = find.byWidgetPredicate(
      (w) => w is AppCard && w.onTap != null,
    );
    expect(kartu, findsAtLeastNWidgets(1));
    await t.ensureVisible(kartu.first);
    await t.tap(kartu.first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    final lokasi =
        router.routerDelegate.currentConfiguration.last.matchedLocation;
    expect(lokasi, startsWith('${Routes.mitraDetailBooking}/'));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
