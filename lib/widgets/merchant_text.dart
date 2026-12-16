import 'package:material_ui/material_ui.dart';

import '../domain/account.dart';
import 'payment_qr.dart';

/// Nama merchant (dan NMID) dari QRIS admin, menggantikan nama tetap
/// "QRIS Rapatin". Cadangannya tetap "QRIS Rapatin" selagi memuat/belum ada QRIS.
class MerchantText extends StatelessWidget {
  const MerchantText({
    super.key,
    this.style,
    this.withNmid = false,
    this.prefix = '',
    this.nmidOnly = false,
    this.bookingId,
    this.disputeId,
  });

  /// QRIS milik transaksi ini (lihat [loadQris]); kosong = QRIS aktif.
  final String? bookingId;
  final String? disputeId;

  final TextStyle? style;
  final bool withNmid;
  final String prefix;

  /// Hanya baris NMID (kosong bila QRIS tak punya NMID).
  final bool nmidOnly;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PaymentSettings>(
      future: loadQris(bookingId: bookingId, disputeId: disputeId),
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
