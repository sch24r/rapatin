import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/theme/app_theme.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/voucher.dart';
import 'package:rapatin/features/penyewa/voucher_screen.dart';

import '../helpers/screen_harness.dart';

void main() {
  testWidgets('pilih voucher: memuat tanpa galat, kartu bisa diketuk', (
    t,
  ) async {
    setupDummy();
    await masuk(kEmailPenyewa);
    deps.backend!
      ..saveVoucher(
        SeedData.adminId,
        const Voucher(
          id: '',
          code: 'HEMAT',
          name: 'Promo Hemat',
          kind: VoucherKind.amount,
          value: 15000,
        ),
      )
      ..claimVoucher(SeedData.renterIds.first, 'HEMAT');
    setLayar(t, 430, 900);
    VoucherChoice? pilih;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => pilih = await pickVoucher(context),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('buka'));
    await t.pumpAndSettle(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    await t.tap(find.text('Promo Hemat'));
    await t.pumpAndSettle();
    expect(pilih?.claim?.voucher.code, 'HEMAT');
  });
}
