import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/bagikan.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/waktu.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/foto_profil.dart';
import '../penyewa/penyewa_shell.dart' show konfirmasiKeluar;
import 'laporan_pdf.dart';

/// M14 · Pendapatan & pencairan.
class PendapatanScreen extends StatelessWidget {
  const PendapatanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cair = Demo.batasPembatalan(
      bookingUtama,
      Demo.lunasContoh(bookingUtama),
    );
    final riwayat = [
      (
        'RPT-0427',
        'BEM Fakultas Teknik',
        'Cair ${tanggalPendek(cair)}',
        1005000,
        false,
      ),
      (
        'RPT-0398',
        'HIMA Sipil',
        'Masuk ${tanggalSingkat(Demo.hari(-6))}',
        785000,
        true,
      ),
      (
        'RPT-0390',
        'BEM Fakultas Teknik',
        'Masuk ${tanggalSingkat(Demo.hari(-8))}',
        900000,
        true,
      ),
      (
        'RPT-0371',
        'UKM Paduan Suara',
        'Masuk ${tanggalSingkat(Demo.hari(-13))}',
        800000,
        true,
      ),
    ];
    return Scaffold(
      appBar: const TopBar(title: 'Pendapatan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          AppCard(
            color: AppColors.primary,
            borderColor: AppColors.primary,
            padding: const EdgeInsets.all(Gap.x20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bersih ${namaBulanDari(Demo.sekarang)}',
                  style: AppText.body.tint(AppColors.primarySoft),
                ),
                Text(
                  rupiah(3490000),
                  style: AppText.display.tint(Colors.white),
                ),
                const SizedBox(height: Gap.x12),
                Row(
                  children: [
                    const Icon(
                      LucideIcons300.landmark,
                      size: 16,
                      color: AppColors.primarySoft,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ditransfer ke BCA ••4821 · a.n. Mamed',
                      style: AppText.caption.tint(AppColors.primarySoft),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          Container(
            padding: const EdgeInsets.all(Gap.x16),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: Radii.lgAll,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('RINCIAN NOVEMBER', style: AppText.monoLabel),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.x8),
                PriceRow('Pendapatan kotor · 4 booking', rupiah(3570000)),
                PriceRow(
                  'Fee Rapatin · 4 × ${rupiah(20000)}',
                  '−${rupiah(80000)}',
                  discount: true,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(color: AppColors.paperLine),
                ),
                PriceRow('Bersih', rupiah(3490000), total: true),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          const InfoBanner(
            icon: LucideIcons300.info,
            message: 'Dana tiap booking cair otomatis setelah masa pembatalan 2×24 jam berakhir (paling lambat 24 jam sebelum acara).',
          ),
          const SizedBox(height: Gap.x24),
          Text('Riwayat pencairan', style: AppText.h2),
          const SizedBox(height: Gap.x8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (kode, org, ket, nominal, masuk) in riwayat)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Gap.x16,
                      vertical: 4,
                    ),
                    leading: IconBox(
                      masuk
                          ? LucideIcons300.circleCheck
                          : LucideIcons300.hourglass,
                      size: 40,
                      bg: masuk ? AppColors.successSoft : AppColors.warningSoft,
                      fg: masuk ? AppColors.success : AppColors.warning,
                    ),
                    title: Text(org, style: AppText.bodyMedium),
                    subtitle: Text('$kode · $ket', style: AppText.caption),
                    trailing: Text(
                      rupiah(nominal),
                      style: AppText.bodyMedium.semi.tint(
                        masuk ? AppColors.text : AppColors.warning,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// M15 · Laporan bulanan.
class LaporanScreen extends StatelessWidget {
  const LaporanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = _laporanDemo();
    final minggu = l.perMinggu;
    final maks = minggu.fold(0, (m, w) => w.$3 > m ? w.$3 : m);
    return Scaffold(
      appBar: TopBar(title: 'Laporan ${namaBulanDari(Demo.sekarang)}'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat(
                  'Rombongan',
                  '4',
                  '+1 dari ${namaBulanDari(Demo.sekarang, -1).substring(0, 3)}',
                ),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(child: _Stat('Orang datang', '81', 'rata-rata 20')),
            ],
          ),
          const SizedBox(height: Gap.x12),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  'Omzet kotor',
                  rupiahShort(3570000),
                  'dari Rapatin',
                ),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(child: _Stat('Rating', '4,8', '32 ulasan')),
            ],
          ),
          const SizedBox(height: Gap.x24),
          Text('Pendapatan bersih per minggu', style: AppText.h2),
          const SizedBox(height: Gap.x12),
          AppCard(
            child: Column(
              children: [
                for (final (label, n, nominal) in minggu)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48,
                          child: Text(
                            label,
                            style: AppText.caption.copyWith(fontSize: 13),
                          ),
                        ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (_, c) => Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                height: 22,
                                width: nominal == 0
                                    ? 4
                                    : c.maxWidth * nominal / maks,
                                decoration: BoxDecoration(
                                  color: nominal == 0
                                      ? AppColors.neutralSoft
                                      : AppColors.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: Gap.x8),
                        SizedBox(
                          width: 84,
                          child: Text(
                            nominal == 0
                                ? 'Belum ada'
                                : '${rupiahShort(nominal)} · $n',
                            textAlign: TextAlign.right,
                            style: AppText.label,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x24),
          Text('Organisasi paling sering', style: AppText.h2),
          const SizedBox(height: Gap.x8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (org, kali) in l.organisasi)
                  ListTile(
                    leading: const IconBox(LucideIcons300.building2, size: 40),
                    title: Text(org, style: AppText.bodyMedium),
                    trailing: Text(
                      '$kali×',
                      style: AppText.bodyMedium.semi.tint(AppColors.primary),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          _TombolPdf(laporan: l),
        ],
      ),
    );
  }
}

LaporanBulanan _laporanDemo() => LaporanBulanan(
  namaTempat: kingKong.nama,
  bulan: namaBulanDari(Demo.sekarang),
  tahun: Demo.sekarang.year,
  rombongan: 4,
  orangDatang: 81,
  kotor: 3570000,
  feePerBooking: Booking.feeMitra,
  rating: kingKong.rating,
  ulasan: kingKong.ulasan,
  perMinggu: const [
    ('1–7', 1, 900000),
    ('8–14', 2, 1585000),
    ('15–21', 1, 1005000),
    ('22–30', 0, 0),
  ],
  organisasi: const [
    ('BEM Fakultas Teknik', 2),
    ('HIMA Sipil', 1),
    ('UKM Paduan Suara', 1),
  ],
);

/// Susun laporan jadi PDF lalu buka lembar bagikan (simpan ke Files/Drive,
/// kirim ke WhatsApp, dsb.).
class _TombolPdf extends StatefulWidget {
  const _TombolPdf({required this.laporan});
  final LaporanBulanan laporan;

  @override
  State<_TombolPdf> createState() => _TombolPdfState();
}

class _TombolPdfState extends State<_TombolPdf> {
  bool _menyusun = false;

  Future<void> _buat() async {
    setState(() => _menyusun = true);
    final l = widget.laporan;
    try {
      final data = await buatLaporanPdf(l);
      if (!mounted) return;
      await bagikanBerkas(
        context,
        data: data,
        nama:
            'Laporan-${l.namaTempat.replaceAll(' ', '-')}-${l.bulan}-${l.tahun}.pdf',
        mimeType: 'application/pdf',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Laporan gagal disusun. Coba lagi.')),
        );
    } finally {
      if (mounted) setState(() => _menyusun = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _menyusun ? null : _buat,
      icon: _menyusun
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(LucideIcons300.fileDown, size: 18),
      label: Text(_menyusun ? 'Menyusun PDF…' : 'Unduh laporan (PDF)'),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.note);
  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption.copyWith(fontSize: 13)),
          Text(value, style: AppText.h1),
          Text(note, style: AppText.label.tint(AppColors.success)),
        ],
      ),
    );
  }
}

/// M17 · Akun Mitra.
class AkunMitraTab extends StatelessWidget {
  const AkunMitraTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Text('Akun', style: AppText.h1),
          const SizedBox(height: Gap.x16),
          ValueListenableBuilder<ProfilMitra>(
            valueListenable: profilMitra,
            builder: (context, p, _) => AppCard(
              onTap: () => Navigator.pushNamed(context, Routes.mitraEditProfil),
              child: Row(
                children: [
                  AvatarProfil(inisial: p.inisial, foto: p.foto),
                  const SizedBox(width: Gap.x16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nama, style: AppText.h3),
                        Text(
                          p.email,
                          style: AppText.caption.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${p.peran} · ${kingKong.nama}',
                          style: AppText.label.tint(AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuTile(
                  icon: LucideIcons300.pencil,
                  title: 'Edit profil',
                  subtitle: 'Foto, nama, email, nomor HP',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraEditProfil),
                ),
                MenuTile(
                  icon: LucideIcons300.wallet,
                  title: 'Pendapatan',
                  subtitle:
                      'Bersih ${namaBulanDari(Demo.sekarang).substring(0, 3)} ${rupiah(3490000)}',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraPendapatan),
                ),
                MenuTile(
                  icon: LucideIcons300.chartColumn,
                  title: 'Laporan bulanan',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraLaporan),
                ),
                MenuTile(
                  icon: LucideIcons300.landmark,
                  title: 'Rekening pencairan',
                  subtitle: 'BCA ••4821',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraDataTempat),
                ),
                MenuTile(
                  icon: LucideIcons300.bell,
                  title: 'Notifikasi',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraNotifikasi),
                ),
                MenuTile(
                  icon: LucideIcons300.messageCircle,
                  title: 'Bantuan',
                  subtitle: 'FAQ dan chat admin Rapatin',
                  onTap: () => Navigator.pushNamed(
                    context,
                    Routes.bantuan,
                    arguments: Peran.mitra,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: MenuTile(
              icon: LucideIcons300.logOut,
              title: 'Keluar',
              danger: true,
              onTap: () => konfirmasiKeluar(context),
            ),
          ),
        ],
      ),
    );
  }
}
