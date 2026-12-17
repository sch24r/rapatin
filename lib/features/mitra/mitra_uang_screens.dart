import 'package:material_ui/material_ui.dart';

import '../../widgets/toast.dart';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/photo_store.dart';
import '../../core/bagikan.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/di/service_locator.dart';
import '../../core/policy/booking_policy.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import 'mitra_laporan_saya_screen.dart';
import 'partner_data.dart';
import 'report_builder.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/live.dart';
import '../../widgets/foto_profil.dart';
import '../../widgets/ubah_sandi_dialog.dart';
import '../penyewa/penyewa_shell.dart'
    show konfirmasiKeluar, konfirmasiHapusAkun;
import 'laporan_pdf.dart';

/// M14 · Pendapatan & pencairan.
class PendapatanScreen extends StatelessWidget {
  const PendapatanScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partnerData,
    builder: (context, _) => DataGate(
      loading: partnerData.loading,
      error: partnerData.error,
      hasData: partnerData.hasData,
      onRetry: partnerData.refresh,
      builder: _content,
    ),
  );

  Widget _content(BuildContext context) {
    final d = partnerData;
    final now = appNow();
    final laporan = buildMonthlyReport(d, now);
    final payouts = [...d.payouts]
      ..sort((a, b) => b.readyAt.compareTo(a.readyAt));
    final rekening = d.user?.payoutAccount;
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
                  'Bersih ${namaBulanDari(now)}',
                  style: AppText.body.tint(AppColors.primarySoft),
                ),
                Text(
                  rupiah(laporan.bersih),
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
                    Expanded(
                      child: Text(
                        rekening == null
                            ? 'Rekening pencairan belum diisi'
                            : 'Ditransfer ke ${rekening.masked}',
                        style: AppText.caption.tint(AppColors.primarySoft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (rekening == null) ...[
            const SizedBox(height: Gap.x12),
            InfoBanner(
              tone: BannerTone.warning,
              message: 'Isi rekening pencairan (bank, nomor, nama pemilik) agar dana bisa ditransfer.',
              trailing: TextButton(
                onPressed: () => navPush(context, Routes.mitraRekening),
                child: const Text('Isi'),
              ),
            ),
          ],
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
                      child: Text(
                        'RINCIAN ${laporan.bulan.toUpperCase()}',
                        style: AppText.monoLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.x8),
                PriceRow(
                  'Pendapatan kotor · ${laporan.rombongan} booking',
                  rupiah(laporan.kotor),
                ),
                PriceRow(
                  'Fee Rapatin · ${laporan.rombongan} × ${rupiah(BookingPolicy.partnerFee)}',
                  '−${rupiah(laporan.fee)}',
                  deduction: true,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(color: AppColors.paperLine),
                ),
                PriceRow('Bersih', rupiah(laporan.bersih), total: true),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          InfoBanner(
            icon: LucideIcons300.info,
            message: BookingPolicy.copy.payoutPolicy,
          ),
          const SizedBox(height: Gap.x24),
          Text('Riwayat pencairan', style: AppText.h2),
          const SizedBox(height: Gap.x8),
          if (payouts.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: LucideIcons300.wallet,
                title: 'Belum ada pencairan',
                message: 'Dana muncul di sini setelah booking lunas.',
              ),
            )
          else
            for (final p in payouts)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.x8),
                child: _PayoutCard(
                  payout: p,
                  booking: d.byId(p.bookingId),
                  onTap: d.byId(p.bookingId) == null
                      ? null
                      : () => navPush(
                          context,
                          Routes.mitraDetailBooking,
                          arguments: p.bookingId,
                        ),
                ),
              ),
        ],
      ),
    );
  }
}

/// M15 · Laporan bulanan.
class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  /// 0 = bulan ini, -1 = bulan lalu, dst. (laporan lama tetap bisa diambil).
  int _geser = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partnerData,
    builder: (context, _) => DataGate(
      loading: partnerData.loading,
      error: partnerData.error,
      hasData: partnerData.hasData,
      onRetry: partnerData.refresh,
      builder: _content,
    ),
  );

  Widget _content(BuildContext context) {
    final kini = appNow();
    final now = DateTime(kini.year, kini.month + _geser);
    final l = buildMonthlyReport(partnerData, now);
    final minggu = l.perMinggu;
    final maks = minggu.fold(0, (m, w) => w.$3 > m ? w.$3 : m);
    final rata = l.rombongan == 0 ? 0 : (l.orangDatang / l.rombongan).round();
    return Scaffold(
      appBar: TopBar(
        title:
            'Laporan ${namaBulanDari(now)}${now.year == kini.year ? '' : ' ${now.year}'}',
        actions: [
          IconButton(
            tooltip: 'Bulan sebelumnya',
            onPressed: _geser <= -24 ? null : () => setState(() => _geser--),
            icon: const Icon(LucideIcons300.chevronLeft),
          ),
          IconButton(
            tooltip: 'Bulan berikutnya',
            onPressed: _geser >= 0 ? null : () => setState(() => _geser++),
            icon: const Icon(LucideIcons300.chevronRight),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat('Rombongan', '${l.rombongan}', 'booking selesai'),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(
                child: _Stat(
                  'Orang datang',
                  '${l.orangDatang}',
                  'rata-rata $rata',
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.x12),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  'Omzet kotor',
                  rupiahShort(l.kotor),
                  'dari Rapatin',
                ),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(
                child: _Stat(
                  'Rating',
                  ratingLabel(l.rating, l.ulasan),
                  '${l.ulasan} ulasan',
                ),
              ),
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
                                width: nominal == 0 || maks == 0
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
            child: l.organisasi.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(Gap.x16),
                    child: Text('Belum ada booking selesai di bulan ini.'),
                  )
                : Column(
                    children: [
                      for (final (org, kali) in l.organisasi)
                        ListTile(
                          leading: const IconBox(
                            LucideIcons300.building2,
                            size: 40,
                          ),
                          title: Text(org, style: AppText.bodyMedium),
                          trailing: Text(
                            '$kali×',
                            style: AppText.bodyMedium.semi.tint(
                              AppColors.primary,
                            ),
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
      final data = await buatLaporanPdf(l, dibuat: appNow());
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
      showToast(context, 'Laporan gagal disusun. Coba lagi.');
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
/// Mitra menutup tempatnya (arsip). Ditolak server bila ada booking berjalan.
Future<void> _tutupTempat(BuildContext context) async {
  final ok = await confirmDialog(
    context,
    title: 'Tutup tempat?',
    message:
        'Tempatmu hilang dari pencarian penyewa dan tidak menerima booking baru. '
        'Riwayat booking dan pencairan tetap tersimpan. Tidak bisa ditutup selagi ada booking berjalan.',
    confirmLabel: 'Tutup tempat',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  final berhasil = await runAction(
    context,
    deps.venues.archiveMine,
    done: 'Tempat ditutup.',
  );
  if (berhasil) await partnerData.refresh();
}

Future<void> _bukaTempat(BuildContext context) async {
  final berhasil = await runAction(
    context,
    deps.venues.reopenMine,
    done: 'Tempat dibuka kembali.',
  );
  if (berhasil) await partnerData.refresh();
}

class AkunMitraTab extends StatelessWidget {
  const AkunMitraTab({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partnerData,
    builder: (context, _) => DataGate(
      loading: partnerData.loading,
      error: partnerData.error,
      hasData: partnerData.hasData,
      onRetry: partnerData.refresh,
      builder: _content,
    ),
  );

  Widget _content(BuildContext context) {
    final d = partnerData;
    final p = d.user;
    final now = appNow();
    final rekening = p?.payoutAccount;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Text('Akun', style: AppText.h1),
          const SizedBox(height: Gap.x16),
          if (p != null)
            AppCard(
              onTap: () => navPush(context, Routes.mitraEditProfil),
              child: Row(
                children: [
                  AvatarProfil(
                    inisial: p.initials,
                    image: p.avatarPath == null
                        ? null
                        : photoProvider(p.avatarPath!),
                  ),
                  const SizedBox(width: Gap.x16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: AppText.h3),
                        Text(
                          p.email,
                          style: AppText.caption.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${p.partnerPosition ?? 'Pengelola'} · ${d.venue?.name ?? '-'}',
                          style: AppText.label.tint(AppColors.primary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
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
                  onTap: () => navPush(context, Routes.mitraEditProfil),
                ),
                MenuTile(
                  icon: LucideIcons300.wallet,
                  title: 'Pendapatan',
                  subtitle:
                      'Bersih ${namaBulanDari(now).substring(0, 3)} ${rupiah(buildMonthlyReport(d, now).bersih)}',
                  onTap: () => navPush(context, Routes.mitraPendapatan),
                ),
                MenuTile(
                  icon: LucideIcons300.chartColumn,
                  title: 'Laporan bulanan',
                  onTap: () => navPush(context, Routes.mitraLaporan),
                ),
                MenuTile(
                  icon: LucideIcons300.triangleAlert,
                  title: 'Laporan & sengketa',
                  subtitle: _subLaporan(
                    RingkasanLaporanMitra(
                      d.bookings,
                      now,
                    ).perluDitanggapi.length,
                  ),
                  onTap: () => navPush(context, Routes.mitraLaporanSaya),
                ),
                MenuTile(
                  icon: LucideIcons300.shieldAlert,
                  title: 'Penalti akun',
                  subtitle: 'Riwayat penalti dan sisa sebelum ditandai',
                  onTap: () => navPush(context, Routes.mitraPenalti),
                ),
                MenuTile(
                  icon: LucideIcons300.landmark,
                  title: 'Rekening pencairan',
                  subtitle: rekening?.masked ?? 'Belum diisi',
                  onTap: () => navPush(context, Routes.mitraRekening),
                ),
                if (partnerData.venue case final v?)
                  MenuTile(
                    icon: LucideIcons300.star,
                    title: 'Ulasan penyewa',
                    subtitle: v.ratingCount == 0
                        ? 'Belum ada ulasan'
                        : '${ratingText(v.rating)} · ${v.ratingCount} ulasan · balas ulasan',
                    onTap: () =>
                        navPush(context, Routes.mitraUlasan, arguments: v.id),
                  ),
                MenuTile(
                  icon: LucideIcons300.bell,
                  title: 'Notifikasi',
                  onTap: () => navPush(context, Routes.mitraNotifikasi),
                ),
                if (partnerData.venue case final v?)
                  if (!v.isArchived)
                    MenuTile(
                      icon: LucideIcons300.store,
                      title: 'Tutup tempat',
                      subtitle: 'Hilang dari pencarian penyewa; riwayat tetap',
                      danger: true,
                      onTap: () => _tutupTempat(context),
                    )
                  else if (v.archiveReason == null)
                    MenuTile(
                      icon: LucideIcons300.store,
                      title: 'Buka kembali tempat',
                      subtitle: 'Tampil lagi dan menerima booking baru',
                      onTap: () => _bukaTempat(context),
                    )
                  else
                    const MenuTile(
                      icon: LucideIcons300.store,
                      title: 'Tempat disuspend admin',
                      subtitle: 'Hubungi admin Rapatin untuk membukanya',
                    ),
                MenuTile(
                  icon: LucideIcons300.keyRound,
                  title: 'Ubah kata sandi',
                  onTap: () => showUbahSandiDialog(context),
                ),
                MenuTile(
                  icon: LucideIcons300.messageCircle,
                  title: 'Bantuan',
                  subtitle: 'FAQ dan chat admin Rapatin',
                  onTap: () =>
                      navPush(context, Routes.bantuan, arguments: Peran.mitra),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuTile(
                  icon: LucideIcons300.logOut,
                  title: 'Keluar',
                  danger: true,
                  onTap: () => konfirmasiKeluar(context),
                ),
                MenuTile(
                  icon: LucideIcons300.userX,
                  title: 'Hapus akun',
                  subtitle:
                      'Data pribadi dihapus, riwayat booking tetap tercatat',
                  danger: true,
                  onTap: () => konfirmasiHapusAkun(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _subLaporan(int perlu) =>
    perlu > 0 ? '$perlu perlu ditanggapi' : 'Laporan penyewa dan statusnya';

/// Satu baris riwayat pencairan; ketuk membuka booking-nya.
class _PayoutCard extends StatelessWidget {
  const _PayoutCard({required this.payout, required this.booking, this.onTap});
  final Payout payout;
  final BookingView? booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = payout;
    final b = booking;
    final paid = p.status == PayoutStatus.paid;
    final cancelled = p.status == PayoutStatus.cancelled;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBox(
            paid
                ? LucideIcons300.circleCheck
                : (cancelled
                      ? LucideIcons300.circleX
                      : LucideIcons300.hourglass),
            size: 40,
            bg: paid
                ? AppColors.successSoft
                : (cancelled ? AppColors.dangerSoft : AppColors.warningSoft),
            fg: paid
                ? AppColors.success
                : (cancelled ? AppColors.danger : AppColors.warning),
          ),
          const SizedBox(width: Gap.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b?.organizationName ?? '-',
                  style: AppText.bodyMedium.semi,
                ),
                const SizedBox(height: 2),
                Text(
                  '${b?.code ?? ''} · ${p.status.label}'
                  '${paid && p.paidAt != null ? ' ${tanggalSingkat(p.paidAt!)}' : (p.status == PayoutStatus.held ? ' · siap ${tanggalSingkat(p.readyAt)}' : '')}'
                  '${p.heldByDispute ? ' · ditahan sengketa' : ''}',
                  style: AppText.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            rupiah(p.net),
            style: AppText.bodyMedium.semi.tint(
              paid ? AppColors.text : AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}
