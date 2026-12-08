import 'package:material_ui/material_ui.dart';

import '../core/di/service_locator.dart';
import '../domain/account.dart';

/// Nama merchant (dan NMID) dari QRIS admin, menggantikan nama tetap
/// "QRIS Rapatin". Cadangannya tetap "QRIS Rapatin" selagi memuat/belum ada QRIS.
class MerchantText extends StatelessWidget {
  const MerchantText({
    super.key,
    this.style,
    this.withNmid = false,
    this.prefix = '',
    this.nmidOnly = false,
  });

  final TextStyle? style;
  final bool withNmid;
  final String prefix;

  /// Hanya baris NMID (kosong bila QRIS tak punya NMID).
  final bool nmidOnly;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PaymentSettings>(
      future: deps.settings.paymentSettings(),
      builder: (context, snap) {
        final s = snap.data;
        if (nmidOnly) {
          return s?.nmid == null
              ? const SizedBox.shrink()
              : Text('NMID ${s!.nmid}', style: style);
        }
        final t = s == null
            ? 'QRIS Rapatin'
            : (withNmid ? s.payeeLabel : s.payeeName);
        return Text('$prefix$t', style: style);
      },
    );
  }
}
