import 'package:material_ui/material_ui.dart';

import '../core/di/service_locator.dart';

import '../core/format.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../domain/booking.dart';
import '../domain/enums.dart';
import 'galeri_bukti.dart';

/// Isi satu laporan untuk salah satu pihak: laporan + foto, lalu tanggapan
/// pihak lawan + foto. Dipakai penyewa dan mitra, sebagai pelapor maupun
/// terlapor, supaya keduanya membaca bukti yang sama sebelum dan sesudah
/// menanggapi.
class KartuLaporan extends StatelessWidget {
  const KartuLaporan({
    super.key,
    required this.dispute,
    required this.viewer,
    this.now,
  });
  final Dispute dispute;

  /// Peran pembaca (renter/partner); menentukan "Laporanmu" vs "Laporan mitra".
  final UserRole viewer;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final d = dispute;
    final pelaporRenter = d.reporterRole == UserRole.renter;
    final penanggap = pelaporRenter ? UserRole.partner : UserRole.renter;
    final teks = pelaporRenter ? d.partnerResponse : d.renterResponse;
    final foto = pelaporRenter ? d.partnerEvidencePaths : d.renterEvidencePaths;
    final sayaPelapor = viewer == d.reporterRole;
    final sayaPenanggap = viewer == penanggap;
    final lawan = pelaporRenter ? 'mitra' : 'penyewa';
    final pelapor = pelaporRenter ? 'penyewa' : 'mitra';
    final lewat = (now ?? appNow()).isAfter(d.partnerDeadline);

    final tanggapan =
        teks ??
        (lewat
            ? (sayaPenanggap
                  ? 'Kamu tidak menanggapi sampai batas ${tanggalJam(d.partnerDeadline)}.'
                  : 'Tidak menanggapi sampai batas ${tanggalJam(d.partnerDeadline)}.')
            : 'Belum menanggapi (batas ${tanggalJam(d.partnerDeadline)}).');

    return Container(
      key: const ValueKey('kartu-laporan'),
      padding: const EdgeInsets.all(Gap.x16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: Radii.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Blok(
            judul: sayaPelapor ? 'Laporanmu' : 'Laporan $pelapor',
            sub: tanggalJam(d.openedAt),
            isi: d.description,
            foto: d.evidencePaths,
          ),
          const SizedBox(height: Gap.x16),
          _Blok(
            judul: sayaPenanggap ? 'Tanggapanmu' : 'Tanggapan $lawan',
            sub: d.partnerResponseTime(pelaporRenter) == null
                ? null
                : tanggalJam(d.partnerResponseTime(pelaporRenter)!),
            isi: tanggapan,
            foto: foto,
            redup: teks == null,
          ),
        ],
      ),
    );
  }
}

extension on Dispute {
  DateTime? partnerResponseTime(bool pelaporRenter) =>
      pelaporRenter ? partnerRespondedAt : renterRespondedAt;
}

class _Blok extends StatelessWidget {
  const _Blok({
    required this.judul,
    required this.isi,
    required this.foto,
    this.sub,
    this.redup = false,
  });
  final String judul;
  final String? sub;
  final String isi;
  final List<String> foto;
  final bool redup;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(sub == null ? judul : '$judul · $sub', style: AppText.caption),
      const SizedBox(height: Gap.x4),
      Text(isi, style: redup ? AppText.body.muted : AppText.body),
      if (foto.isNotEmpty) ...[
        const SizedBox(height: Gap.x8),
        GaleriBukti(paths: foto),
      ],
    ],
  );
}
