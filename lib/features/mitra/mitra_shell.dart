import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:lucide_icons_flutter/lucide_icons_500.dart';

import '../../app.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/di/service_locator.dart';
import '../../domain/enums.dart';
import '../../widgets/live.dart';
import '../shared/notifications.dart';
import 'partner_data.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/nav_bar.dart';
import 'mitra_booking_screens.dart';
import 'mitra_laporan_saya_screen.dart';
import 'mitra_tempat_screens.dart';
import 'mitra_uang_screens.dart';

/// Kerangka peran Mitra: Beranda, Booking, Jadwal, Tempat, Akun.
class MitraShell extends StatefulWidget {
  const MitraShell({super.key, this.initialTab = 0});
  final int initialTab;

  /// Jumlah tab di bilah navigasi (batas `?tab=` di URL).
  static const tabCount = 5;

  /// Indeks tab Booking, Tempat, dan Akun.
  static const tabBooking = 1;
  static const tabTempat = 3;
  static const tabAkun = 4;

  @override
  State<MitraShell> createState() => _MitraShellState();
}

class _MitraShellState extends State<MitraShell> {
  late int _tab = widget.initialTab;

  /// Ganti tab dan catat di URL (`?tab=`), supaya refresh/back browser tetap
  /// di tab yang sama.
  void _go(int i) {
    setState(() => _tab = i);
    context.go(routeLocation(Routes.mitra, i));
  }

  @override
  void didUpdateWidget(MitraShell old) {
    super.didUpdateWidget(old);
    if (widget.initialTab != old.initialTab) _tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    return ShellBackHandler(
      diBeranda: _tab == 0,
      keBeranda: () => _go(0),
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            MitraBerandaTab(onBooking: () => _go(1)),
            const BookingMasukTab(),
            const JadwalTab(),
            const KelolaTempatTab(),
            const AkunMitraTab(),
          ],
        ),
        bottomNavigationBar: AppNavBar(
          index: _tab,
          onChanged: _go,
          items: const [
            NavItem(
              LucideIcons300.house,
              'Beranda',
              activeIcon: LucideIcons500.house,
            ),
            NavItem(
              LucideIcons300.ticket,
              'Booking',
              activeIcon: LucideIcons500.ticket,
            ),
            NavItem(
              LucideIcons300.calendar,
              'Jadwal',
              activeIcon: LucideIcons500.calendar,
            ),
            NavItem(
              LucideIcons300.store,
              'Tempat',
              activeIcon: LucideIcons500.store,
            ),
            NavItem(
              LucideIcons300.user,
              'Akun',
              activeIcon: LucideIcons500.user,
            ),
          ],
        ),
      ),
    );
  }
}

/// M03 · Beranda Mitra.
class MitraBerandaTab extends StatelessWidget {
  const MitraBerandaTab({super.key, required this.onBooking});
  final VoidCallback onBooking;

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
    final data = partnerData;
    final now = appNow();
    final perlu = data.needsResponse;
    final venue = data.venue;
    final user = data.user;
    final bulanIni = data.bookings
        .where(
          (b) =>
              b.status == BookingStatus.completed &&
              b.booking.startsAt.year == now.year &&
              b.booking.startsAt.month == now.month,
        )
        .toList();
    final bersih = bulanIni.fold<int>(0, (a, b) => a + b.booking.price.net);
    final siap = data.ready;
    final siapNet = siap.fold<int>(0, (a, p) => a + p.net);
    final rekening = user?.payoutAccount;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${salamWaktu(now)}, ${user?.firstName ?? ''}',
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            venue?.name ?? 'Belum ada tempat',
                            style: AppText.h2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'MITRA',
                            style: AppText.monoLabel
                                .tint(AppColors.text)
                                .copyWith(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const BellButton(route: Routes.mitraNotifikasi),
            ],
          ),
          const SizedBox(height: Gap.x16),
          AppCard(
            color: AppColors.primary,
            borderColor: AppColors.primary,
            padding: const EdgeInsets.all(Gap.x20),
            onTap: () => navPush(context, Routes.mitraLaporan),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Laporan ${namaBulanDari(now)}',
                        style: AppText.body.tint(AppColors.primarySoft),
                      ),
                    ),
                    const Icon(
                      LucideIcons300.chevronRight,
                      color: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${bulanIni.length} rombongan',
                  style: AppText.display.tint(Colors.white),
                ),
                Text(
                  '${rupiahShort(bersih)} bersih dari Rapatin',
                  style: AppText.body.tint(AppColors.primarySoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Ringkas(
                    icon: LucideIcons300.ticket,
                    tone: AppColors.warning,
                    bg: AppColors.warningSoft,
                    label: 'Perlu konfirmasi',
                    value: '${perlu.length} booking',
                    note:
                        'Balas < ${BookingPolicy.partnerResponseBusinessMinutes} mnt jam buka',
                    onTap: onBooking,
                  ),
                ),
                const SizedBox(width: Gap.x12),
                Expanded(
                  child: _Ringkas(
                    icon: LucideIcons300.wallet,
                    tone: AppColors.success,
                    bg: AppColors.successSoft,
                    label: 'Siap dicairkan',
                    value: rupiah(siapNet),
                    note:
                        '${siap.length} booking · ${rekening == null ? 'rekening belum diisi' : rekening.masked}',
                    onTap: () => navPush(context, Routes.mitraPendapatan),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x12),
          _KartuLaporan(ringkasan: RingkasanLaporanMitra(data.bookings, now)),
          const SizedBox(height: Gap.x16),
          const _CheckInCard(),
          const SizedBox(height: Gap.x24),
          SectionHeader(
            title: 'Booking masuk',
            action: 'Lihat semua',
            onAction: onBooking,
          ),
          const SizedBox(height: Gap.x8),
          if (perlu.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: LucideIcons300.circleCheck,
                title: 'Semua sudah dibalas',
                message: 'Booking baru akan muncul di sini dan kamu dapat notifikasi.',
              ),
            ),
          for (final b in perlu.take(2)) ...[
            BookingMasukCard(
              booking: b,
              onTap: () => navPush(
                context,
                Routes.mitraDetailBooking,
                arguments: b.booking.id,
              ),
              onTolak: () => tolakBooking(context, b),
              onTerima: () => terimaBooking(context, b),
            ),
            const SizedBox(height: Gap.x12),
          ],
        ],
      ),
    );
  }
}

/// Check-in tamu lewat kode booking (kasir).
class _CheckInCard extends StatefulWidget {
  const _CheckInCard();

  @override
  State<_CheckInCard> createState() => _CheckInCardState();
}

class _CheckInCardState extends State<_CheckInCard> {
  final _kode = TextEditingController();

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final k = _kode.text.trim().toUpperCase();
    if (k.isEmpty) return;
    final ok = await runAction(
      context,
      () => deps.bookings.checkIn(k),
      done: 'Check-in $k dicatat.',
    );
    if (ok) _kode.clear();
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Check-in tamu', style: AppText.h3),
        const SizedBox(height: 2),
        Text(
          'Masukkan kode booking dari penyewa. Dibuka ${BookingPolicy.checkInOpensBeforeMinutes} menit sebelum acara.',
          style: AppText.caption,
        ),
        const SizedBox(height: Gap.x12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _kode,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'RPT-0000'),
                onSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(width: Gap.x8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: _submit,
              child: const Text('Check-in'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Laporan/sengketa yang perlu perhatian mitra; disembunyikan bila kosong.
class _KartuLaporan extends StatelessWidget {
  const _KartuLaporan({required this.ringkasan});
  final RingkasanLaporanMitra ringkasan;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    if (r.kosong) return const SizedBox.shrink();
    final perlu = r.perluDitanggapi.length;
    final bahaya = perlu > 0;
    return _Ringkas(
      icon: LucideIcons300.shieldAlert,
      tone: bahaya ? AppColors.warning : AppColors.primary,
      bg: bahaya ? AppColors.warningSoft : AppColors.primarySoft,
      label: 'Laporan & sengketa',
      value: bahaya
          ? '$perlu perlu ditanggapi'
          : '${r.menungguHasil.length} menunggu hasil',
      note: bahaya
          ? 'Tanggapi sebelum ${tanggalJam(r.perluDitanggapi.first.$2.partnerDeadline)}'
          : [
              if (r.gantiRugiBelumLunas.isNotEmpty)
                '${r.gantiRugiBelumLunas.length} ganti rugi belum lunas',
              if (r.menungguHasil.isNotEmpty && perlu == 0)
                'Penyewa/admin sedang memproses',
            ].join(' · '),
      onTap: () => navPush(context, Routes.mitraLaporanSaya),
    );
  }
}

class _Ringkas extends StatelessWidget {
  const _Ringkas({
    required this.icon,
    required this.tone,
    required this.bg,
    required this.label,
    required this.value,
    required this.note,
    this.onTap,
  });
  final IconData icon;
  final Color tone;
  final Color bg;
  final String label;
  final String value;
  final String note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon, bg: bg, fg: tone),
          const SizedBox(height: Gap.x12),
          Text(label, style: AppText.caption.copyWith(fontSize: 13)),
          Text(value, style: AppText.h3.bold),
          const SizedBox(height: 2),
          Text(note, style: AppText.label.tint(tone)),
        ],
      ),
    );
  }
}
