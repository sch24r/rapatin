import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../domain/booking.dart';

enum SlipCap {
  terkonfirmasi('TERKONFIRMASI', AppColors.primary),
  lunas('LUNAS', AppColors.success),
  menunggu('MENUNGGU', AppColors.warning);

  const SlipCap(this.label, this.color);
  final String label;
  final Color color;
}

/// Slip reservasi khas Rapatin: kertas, label mono, garis putus-putus, dan cap.
class SlipReservasi extends StatelessWidget {
  const SlipReservasi({
    super.key,
    required this.booking,
    this.cap,
    this.compact = false,
  });

  final BookingView booking;
  final SlipCap? cap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final bk = b.booking;
    final rows = <(String, String)>[
      ('Panitia', b.organizationName),
      ('Jumlah', '${bk.guestCount} orang'),
      (
        'Waktu',
        '${tanggalPendek(bk.startsAt)} · ${jamRentang(bk.startsAt, bk.endsAt)}',
      ),
      ('Ruang', b.room.name),
      if (!compact) ('Total', rupiah(bk.totalAmount)),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(Radii.md),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A2B1D14),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('SLIP RESERVASI', style: AppText.monoLabel)),
              Text('#${b.code}', style: AppText.monoLabel),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            b.venue.name.toUpperCase(),
            style: AppText.h1.copyWith(letterSpacing: -0.2),
          ),
          const SizedBox(height: 4),
          for (final (k, v) in rows) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Text(k, style: AppText.body.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      v,
                      textAlign: TextAlign.right,
                      style: AppText.bodyMedium.semi,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.paperLine),
          ],
          const SizedBox(height: 10),
          const _DashedLine(),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Dipesan lewat\naplikasi Rapatin',
                  style: AppText.monoLabel.copyWith(letterSpacing: 0.4),
                ),
              ),
              if (cap != null) Stamp(cap!),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cap miring bergaya stempel.
class Stamp extends StatelessWidget {
  const Stamp(this.cap, {super.key});
  final SlipCap cap;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -6 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: cap.color, width: 2.5),
        ),
        child: Text(
          cap.label,
          style: AppText.monoCode.tint(cap.color).copyWith(fontSize: 15),
        ),
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final count = (c.maxWidth / 9).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: 5, height: 1.5, color: AppColors.neutral),
          ),
        );
      },
    );
  }
}
