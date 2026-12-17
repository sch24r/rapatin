import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/admin/admin_widgets.dart';
import 'package:rapatin/core/theme/app_colors.dart';
import 'package:rapatin/widgets/common.dart';

Color? _warna(WidgetTester t, String teks) =>
    t.widget<Text>(find.text(teks)).style?.color;

/// Fee Rapatin: merah di sisi mitra (pengurang), hijau di admin (pemasukan).
void main() {
  testWidgets('PriceRow: deduction merah, discount tetap hijau', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            PriceRow('Fee', '−Rp20.000', deduction: true),
            PriceRow('Diskon', '−Rp5.000', discount: true),
          ],
        ),
      ),
    );
    expect(_warna(t, '−Rp20.000'), AppColors.danger);
    expect(_warna(t, '−Rp5.000'), AppColors.success);
  });

  testWidgets('admin: RincianRow valueColor hijau diterapkan', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: RincianRow(
          'Fee Rapatin',
          '−Rp20.000',
          valueColor: AppColors.success,
        ),
      ),
    );
    expect(_warna(t, '−Rp20.000'), AppColors.success);
  });
}
