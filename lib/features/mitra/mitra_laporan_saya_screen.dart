import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';

/// Laporan penyewa yang diajukan mitra dan sengketa pada booking mitra, dengan
/// status, tanggapan penyewa, dan ganti rugi.
class MitraLaporanSayaScreen extends StatelessWidget {
  const MitraLaporanSayaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laporan & sengketa')),
    body: Live<List<BookingView>>(
      load: deps.bookings.forPartner,
      changes: [deps.bookings.changes],
      builder: (context, semua, _) {
        final list = <(BookingView, Dispute)>[
          for (final b in semua)
            for (final d in b.disputes) (b, d),
        ]..sort((a, b) => b.$2.openedAt.compareTo(a.$2.openedAt));
        if (list.isEmpty) {
          return const Center(child: Text('Belum ada laporan atau sengketa.'));
        }
        return ListView(
          padding: const EdgeInsets.all(Gap.x20),
          children: [
            for (final (b, d) in list)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.x8),
                child: AppCard(
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => _Detail(b: b, d: d),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.isPartnerReport
                                  ? 'Laporanmu: ${b.booking.eventName}'
                                  : 'Sengketa penyewa: ${b.booking.eventName}',
                              style: AppText.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${statusLaporanMitra(d, DateTime.now())} · ${tanggalJam(d.openedAt)}',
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

/// Status laporan/sengketa dari sudut pandang mitra. Tenggat tanggapan 24 jam
/// ([Dispute.partnerDeadline]); lewat tenggat, admin boleh memutuskan.
String statusLaporanMitra(Dispute d, DateTime now) {
  if (d.status != DisputeStatus.open) {
    return 'Diputuskan: ${d.outcome?.label ?? '-'}';
  }
  final lewat = now.isAfter(d.partnerDeadline);
  if (d.isPartnerReport) {
    if (d.renterRespondedAt != null) return 'Menunggu keputusan admin';
    return lewat
        ? 'Penyewa tidak menanggapi, menunggu keputusan admin'
        : 'Menunggu tanggapan penyewa (batas ${tanggalJam(d.partnerDeadline)})';
  }
  if (d.partnerRespondedAt != null) return 'Menunggu keputusan admin';
  return lewat
      ? 'Tenggat tanggapanmu lewat, menunggu keputusan admin'
      : 'Perlu kamu tanggapi sebelum ${tanggalJam(d.partnerDeadline)}';
}

/// Ringkasan laporan/sengketa untuk beranda mitra.
class RingkasanLaporanMitra {
  RingkasanLaporanMitra(Iterable<BookingView> bookings, DateTime now) {
    for (final b in bookings) {
      for (final d in b.disputes) {
        final lewat = now.isAfter(d.partnerDeadline);
        if (d.status == DisputeStatus.open) {
          if (!d.isPartnerReport && d.partnerRespondedAt == null && !lewat) {
            perluDitanggapi.add((b, d));
          } else {
            menungguHasil.add((b, d));
          }
        }
        if (d.isPartnerReport && d.hasDamages && !d.damagesSettled) {
          gantiRugiBelumLunas.add((b, d));
        }
      }
    }
    perluDitanggapi.sort(
      (a, b) => a.$2.partnerDeadline.compareTo(b.$2.partnerDeadline),
    );
  }

  /// Penyewa melapor, mitra belum menanggapi dan tenggat 24 jam belum lewat.
  final perluDitanggapi = <(BookingView, Dispute)>[];

  /// Masih terbuka tetapi giliran penyewa atau admin.
  final menungguHasil = <(BookingView, Dispute)>[];

  /// Ganti rugi dari laporanmu yang belum lunas/dibebaskan.
  final gantiRugiBelumLunas = <(BookingView, Dispute)>[];

  bool get kosong =>
      perluDitanggapi.isEmpty &&
      menungguHasil.isEmpty &&
      gantiRugiBelumLunas.isEmpty;
}

class _Detail extends StatelessWidget {
  const _Detail({required this.b, required this.d});
  final BookingView b;
  final Dispute d;

  Widget _baris(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: Gap.x8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(k, style: AppText.caption)),
        Expanded(child: Text(v, style: AppText.body)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            d.isPartnerReport ? 'Laporanmu' : 'Sengketa penyewa',
            style: AppText.h3,
          ),
          const SizedBox(height: Gap.x12),
          _baris('Status', statusLaporanMitra(d, DateTime.now())),
          _baris('Booking', '${b.booking.eventName} · ${b.renterName}'),
          _baris('Diajukan', tanggalJam(d.openedAt)),
          _baris('Isi laporan', d.description),
          if (d.partnerResponse != null)
            _baris('Tanggapanmu', d.partnerResponse!),
          if (d.renterResponse != null)
            _baris('Tanggapan penyewa', d.renterResponse!),
          if (d.adminNote != null) _baris('Catatan admin', d.adminNote!),
          if (d.partialRefundAmount != null)
            _baris('Refund sebagian', rupiah(d.partialRefundAmount!)),
          if (d.hasDamages) ...[
            _baris('Ganti rugi', rupiah(d.damagesAmount!)),
            _baris('Sudah dibayar', rupiah(d.damagesPaid)),
            _baris(
              'Status ganti rugi',
              d.damagesWaivedAt != null
                  ? 'Dibebaskan admin'
                  : d.damagesSettled
                  ? 'Lunas'
                  : d.damagesOverdueAt != null
                  ? 'Lewat tenggat'
                  : 'Batas bayar ${tanggalJam(d.damagesDueAt!)}',
            ),
            if (d.damagesForwardedAt != null)
              _baris(
                'Diteruskan ke kamu',
                'Ref ${d.damagesForwardReference ?? '-'} · '
                    '${tanggalJam(d.damagesForwardedAt!)}',
              ),
          ],
        ],
      ),
    ),
  );
}
