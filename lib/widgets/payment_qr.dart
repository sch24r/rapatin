import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/di/service_locator.dart';
import '../core/qris/qris_codec.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../domain/account.dart';

/// QRIS dinamis untuk [amount]: QRIS statis admin diubah per booking.
/// Bila admin belum memasang QRIS, tampil "QRIS belum tersedia".
/// QRIS milik transaksi: dikunci saat booking dibuat ([bookingId]) atau saat
/// keputusan ganti rugi ([disputeId]); keduanya kosong = QRIS aktif sekarang.
/// QRIS baru hanya berlaku untuk transaksi berikutnya.
Future<PaymentSettings> loadQris({String? bookingId, String? disputeId}) =>
    disputeId != null
    ? deps.settings.damagesQris(disputeId)
    : bookingId != null
    ? deps.settings.bookingQris(bookingId)
    : deps.settings.paymentSettings();

/// Memuat QRIS lewat [loadQris] dan memuat ulang saat booking/ganti rugi
/// berubah (admin memindahkan QRIS-nya). QRIS transaksi terkunci, jadi
/// pengaturan pembayaran hanya didengarkan bila tanpa [bookingId] dan
/// [disputeId] (QRIS aktif). Data lama tetap tampil selagi memuat ulang.
class QrisBuilder extends StatefulWidget {
  const QrisBuilder({
    super.key,
    this.bookingId,
    this.disputeId,
    required this.builder,
  });
  final String? bookingId;
  final String? disputeId;
  final Widget Function(BuildContext, AsyncSnapshot<PaymentSettings>) builder;

  @override
  State<QrisBuilder> createState() => _QrisBuilderState();
}

class _QrisBuilderState extends State<QrisBuilder> {
  late Future<PaymentSettings> _f = _ambil();
  final _subs = <StreamSubscription<void>>[];

  Future<PaymentSettings> _ambil() =>
      loadQris(bookingId: widget.bookingId, disputeId: widget.disputeId);

  void _segarkan() {
    if (mounted) {
      setState(() {
        _f = _ambil();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _subs.add(deps.bookings.changes.listen((_) => _segarkan()));
    _jagaPengaturan();
  }

  StreamSubscription<void>? _subPengaturan;

  bool get _qrisAktif => widget.bookingId == null && widget.disputeId == null;

  void _jagaPengaturan() {
    if (_qrisAktif && _subPengaturan == null) {
      _subPengaturan = deps.settings.changes.listen((_) => _segarkan());
    } else if (!_qrisAktif) {
      _subPengaturan?.cancel();
      _subPengaturan = null;
    }
  }

  @override
  void didUpdateWidget(QrisBuilder old) {
    super.didUpdateWidget(old);
    if (old.bookingId != widget.bookingId ||
        old.disputeId != widget.disputeId) {
      _f = _ambil();
      _jagaPengaturan();
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subPengaturan?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<PaymentSettings>(future: _f, builder: widget.builder);
}

class PaymentQr extends StatelessWidget {
  const PaymentQr({
    super.key,
    required this.amount,
    this.size = 180,
    this.bookingId,
    this.disputeId,
  });

  final String? bookingId;
  final String? disputeId;

  final int amount;
  final double size;

  @override
  Widget build(BuildContext context) {
    return QrisBuilder(
      bookingId: bookingId,
      disputeId: disputeId,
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
