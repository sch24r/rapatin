import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../widgets/common.dart';
import '../../widgets/kartu_laporan.dart';
import '../../widgets/live.dart';

/// Riwayat peringatan akun penyewa (dari laporan mitra yang terbukti atau ganti
/// rugi yang tak dibayar). 3 peringatan menandai akun "bermasalah" di admin.
class PeringatanScreen extends StatelessWidget {
  const PeringatanScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TopBar(title: 'Peringatan akun'),
    body: Live<List<RenterWarning>>(
      load: deps.bookings.myWarnings,
      changes: [deps.bookings.changes],
      builder: (context, list, _) {
        const batas = BookingPolicy.renterWarningLimit;
        final kasus = list.kasus;
        return ListView(
          padding: const EdgeInsets.all(Gap.x20),
          children: [
            InfoBanner(
              tone: kasus >= batas ? BannerTone.danger : BannerTone.info,
              icon: LucideIcons300.triangleAlert,
              title: list.isEmpty
                  ? 'Tidak ada peringatan'
                  : '$kasus peringatan',
              message: kasus >= batas
                  ? 'Akunmu ditandai bermasalah dan dipantau admin.'
                  : 'Akun ditandai bermasalah bila mencapai $batas peringatan. '
                        'Sisa ${batas - kasus} sebelum ditandai.'
                        '${list.length > kasus ? ' Satu laporan dihitung sekali, walau tercatat dua kali.' : ''}',
            ),
            const SizedBox(height: Gap.x16),
            for (final w in list)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.x8),
                child: AppCard(
                  onTap: () => _detail(context, w),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.reason.label, style: AppText.bodyMedium),
                            const SizedBox(height: 4),
                            Text(
                              tanggalJam(w.createdAt),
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

void _detail(BuildContext context, RenterWarning w) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _DetailPeringatan(w: w),
  );
}

class _DetailPeringatan extends StatelessWidget {
  const _DetailPeringatan({required this.w});
  final RenterWarning w;

  @override
  Widget build(BuildContext context) => Live<List<BookingView>>(
    load: deps.bookings.forRenter,
    changes: [deps.bookings.changes],
    builder: (context, semua, _) {
      BookingView? b;
      for (final x in semua) {
        if (x.booking.id == w.bookingId) b = x;
      }
      Dispute? d;
      for (final x in b?.disputes ?? const <Dispute>[]) {
        if (x.id == w.disputeId) d = x;
      }
      Widget baris(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.x8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 120, child: Text(k, style: AppText.caption)),
            Expanded(child: Text(v, style: AppText.body)),
          ],
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.reason.label, style: AppText.h3),
              const SizedBox(height: Gap.x12),
              baris('Tanggal', tanggalJam(w.createdAt)),
              if (b == null)
                baris('Booking', 'Tidak ditemukan')
              else ...[
                baris('Booking', b.booking.eventName),
                baris('Tempat', '${b.venue.name} · ${b.room.name}'),
                baris('Jadwal', tanggalJam(b.booking.startsAt)),
              ],
              if (d != null) ...[
                KartuLaporan(dispute: d, viewer: UserRole.renter),
                const SizedBox(height: Gap.x12),
                if (d.adminNote != null) baris('Catatan admin', d.adminNote!),
                if (d.hasDamages) ...[
                  baris('Ganti rugi', rupiah(d.damagesAmount!)),
                  baris('Sudah dibayar', rupiah(d.damagesPaid)),
                  baris(
                    'Status',
                    d.damagesWaivedAt != null
                        ? 'Dibebaskan admin'
                        : d.damagesSettled
                        ? 'Lunas'
                        : d.damagesOverdueAt != null
                        ? 'Lewat tenggat, akun diblokir untuk booking baru'
                        : 'Batas bayar ${tanggalJam(d.damagesDueAt!)}',
                  ),
                ],
              ],
            ],
          ),
        ),
      );
    },
  );
}
