import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/di/service_locator.dart';
import '../core/qris/qris_codec.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../domain/account.dart';

/// QRIS dinamis untuk [amount]: QRIS statis admin diubah per booking.
/// Bila admin belum memasang QRIS, tampil "QRIS belum tersedia".
class PaymentQr extends StatelessWidget {
  const PaymentQr({super.key, required this.amount, this.size = 180});

  final int amount;
  final double size;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PaymentSettings>(
      future: deps.settings.paymentSettings(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return SizedBox.square(
            dimension: size,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        final emv = snap.data!.qrisEmv;
        if (emv == null || emv.isEmpty) return QrisUnavailable(size: size);
        final String data;
        try {
          data = QrisCodec.toDynamic(emv, amount);
        } on QrisException {
          return QrisUnavailable(size: size);
        }
        return Semantics(
          label: 'Kode QRIS ${snap.data!.payeeName}',
          image: true,
          child: QrImageView(
            data: data,
            size: size,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
          ),
        );
      },
    );
  }
}

class QrisUnavailable extends StatelessWidget {
  const QrisUnavailable({super.key, this.size = 180});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.qr_code_2, size: 40, color: AppColors.neutral),
          const SizedBox(height: 8),
          Text('QRIS belum tersedia', style: AppText.label),
          const SizedBox(height: 4),
          Text(
            'Coba lagi nanti. Pembayaran belum bisa dilakukan.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    ),
  );
}
