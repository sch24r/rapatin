import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/rincian_penalti.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/booking.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';

/// Riwayat penalti akun mitra (membatalkan booking lunas, atau laporan penyewa
/// yang dinyatakan benar). 3 penalti menandai akun "bermasalah" di admin.
class MitraPenaltiScreen extends StatelessWidget {
  const MitraPenaltiScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Penalti akun')),
    body: Live<List<PartnerPenalty>>(
      load: deps.bookings.myPenalties,
      changes: [deps.bookings.changes],
      builder: (context, list, _) {
        const batas = BookingPolicy.penaltyWarningCount;
        return ListView(
          padding: const EdgeInsets.all(Gap.x20),
          children: [
            InfoBanner(
              tone: list.length >= batas ? BannerTone.danger : BannerTone.info,
              icon: LucideIcons300.triangleAlert,
              title: list.isEmpty
                  ? 'Tidak ada penalti'
                  : '${list.length} penalti',
              message: list.length >= batas
                  ? 'Akunmu ditandai bermasalah dan dipantau admin.'
                  : 'Akun ditandai bermasalah bila mencapai $batas penalti. '
                        'Sisa ${batas - list.length} sebelum ditandai.',
            ),
            const SizedBox(height: Gap.x16),
            for (final p in list)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.x8),
                child: AppCard(
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => _Detail(p: p),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.reason.label, style: AppText.bodyMedium),
                            const SizedBox(height: 4),
                            Text(
                              tanggalJam(p.createdAt),
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(LucideIcons300.chevronRight, size: 18),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.p});
  final PartnerPenalty p;

  @override
  Widget build(BuildContext context) => Live<List<BookingView>>(
    load: deps.bookings.forPartner,
    changes: [deps.bookings.changes],
    builder: (context, semua, _) {
      BookingView? b;
      for (final x in semua) {
        if (x.booking.id == p.bookingId) b = x;
      }
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Detail penalti', style: AppText.h3),
              const SizedBox(height: Gap.x12),
              for (final (k, v) in rincianPenalti(p, b, admin: false))
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.x8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(k, style: AppText.caption),
                      ),
                      Expanded(child: Text(v, style: AppText.body)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
