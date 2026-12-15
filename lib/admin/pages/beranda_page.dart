import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  String _sapaan(DateTime t) {
    final h = t.hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AdminStore>();
    final now = s.sekarang;
    final tugas =
        s.verifikasiMenunggu.length +
        s.tempatMenunggu.length +
        s.refundMenunggu.length +
        s.pencairanMenunggu.length +
        s.sengketaPerluTindakan.length +
        s.chatPerluDibalas;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: '${_sapaan(now)}, Admin',
            subtitle: tugas == 0
                ? '${tanggalPendek(now)} · Semua antrian beres.'
                : '${tanggalPendek(now)} · $tugas tugas menunggu, mulai dari yang tenggatnya paling dekat.',
          ),
          _QuickStats(store: s),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final chart = _PanelStatistik(store: s);
              final antrian = _PanelAntrian(store: s);
              if (c.maxWidth < 1000) {
                return Column(
                  children: [chart, const SizedBox(height: 12), antrian],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: chart),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: antrian),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _PanelBookingTerbaru(store: s),
        ],
      ),
    );
  }
}

// ───────────────────────── Quick stats ─────────────────────────

class _QuickStats extends StatelessWidget {
  const _QuickStats({required this.store});
  final AdminStore store;

  bool _adaTerlambat(Iterable<DateTime> tenggat) =>
      tenggat.any((t) => t.isBefore(store.sekarang));

  @override
  Widget build(BuildContext context) {
    final s = store;
    final tiles = [
      StatTile(
        icon: LucideIcons300.receiptText,
        value: '${s.verifikasiMenunggu.length}',
        label: 'Bukti bayar\nmenunggu',
        highlight: true,
        alert: _adaTerlambat(s.verifikasiMenunggu.map((v) => v.tenggat)),
        onTap: () => context.go('/verifikasi'),
      ),
      StatTile(
        icon: LucideIcons300.store,
        value: '${s.tempatMenunggu.length}',
        label: 'Tempat menunggu\nverifikasi',
        alert: _adaTerlambat(s.tempatMenunggu.map((t) => t.tenggat)),
        onTap: () => context.go('/tempat'),
      ),
      StatTile(
        icon: LucideIcons300.undo2,
        value: '${s.refundMenunggu.length}',
        label: 'Refund\nperlu ditransfer',
        alert: _adaTerlambat(s.refundMenunggu.map((r) => r.tenggat)),
        onTap: () => context.go('/refund'),
      ),
      StatTile(
        icon: LucideIcons300.wallet,
        value: '${s.pencairanMenunggu.length}',
        label: 'Pencairan\nke mitra',
        alert: _adaTerlambat(s.pencairanMenunggu.map((p) => p.tenggat)),
        onTap: () => context.go('/pencairan'),
      ),
      StatTile(
        icon: LucideIcons300.shieldAlert,
        value: '${s.sengketaTerbuka.length}',
        label: 'Sengketa\nterbuka',
        alert: _adaTerlambat(
          s.sengketaTerbuka.map((x) => x.dispute.adminDeadline),
        ),
        onTap: () => context.go('/sengketa'),
      ),
      StatTile(
        icon: LucideIcons300.receiptText,
        value: '${s.gantiRugiMenunggu.length}',
        label: 'Bukti ganti rugi\nmenunggu',
        alert: s.gantiRugiMenunggu.isNotEmpty,
        onTap: () => context.go('/sengketa'),
      ),
      StatTile(
        icon: LucideIcons300.triangleAlert,
        value: '${s.gantiRugiMenunggak.length}',
        label: 'Ganti rugi\nmenunggak',
        alert: s.gantiRugiMenunggak.isNotEmpty,
        onTap: () => context.go('/sengketa'),
      ),
      StatTile(
        icon: LucideIcons300.messagesSquare,
        value: '${s.chatPerluDibalas}',
        label: 'Chat\nbelum dibalas',
        onTap: () => context.go('/chat'),
      ),
    ];

    // Jumlah kolom dihitung dari lebar luar (bukan LayoutBuilder di dalam
    // panel) supaya panel ini bisa dibungkus IntrinsicHeight.
    Widget panelTugas(double lebarIsi) => Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelHeader(
            title: 'Perlu ditindak',
            subtitle: 'Titik merah: ada item yang sudah lewat tenggat',
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              final kolom = lebarIsi >= 640 ? 5 : (lebarIsi >= 420 ? 3 : 2);
              const gap = 10.0;
              // Per baris memakai IntrinsicHeight supaya semua kotak dalam
              // satu baris sama tinggi walau labelnya terbungkus beda baris.
              return Column(
                children: [
                  for (var i = 0; i < tiles.length; i += kolom) ...[
                    if (i > 0) const SizedBox(height: gap),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var j = i; j < i + kolom; j++) ...[
                            if (j > i) const SizedBox(width: gap),
                            Expanded(
                              child: j < tiles.length
                                  ? tiles[j]
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );

    // Angka informasi (bukan tugas) dipisah dari antrian supaya "Perlu
    // ditindak" hanya berisi hal yang harus dikerjakan admin.
    final ringkasan = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelHeader(title: 'Ringkasan'),
          const SizedBox(height: 12),
          _Metrik(
            icon: LucideIcons300.calendarCheck,
            nilai: '${s.bookingHariIni} rapat',
            label: 'Berlangsung hari ini',
            onTap: () => context.go('/booking'),
          ),
          const Divider(height: 20, color: AdminColors.line),
          _Metrik(
            icon: LucideIcons300.trendingUp,
            nilai: rupiahShort(s.pendapatanBulanIni),
            // Pendapatan Rapatin (biaya layanan + fee − kode unik).
            label: 'Pendapatan Rapatin ${namaBulan[s.sekarang.month - 1]}',
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, c) {
        // Padding Panel kiri+kanan.
        const padPanel = 40.0;
        if (c.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              panelTugas(c.maxWidth - padPanel),
              const SizedBox(height: 12),
              ringkasan,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: panelTugas(c.maxWidth - 292 - padPanel)),
              const SizedBox(width: 12),
              SizedBox(width: 280, child: ringkasan),
            ],
          ),
        );
      },
    );
  }
}

/// Satu angka di panel Ringkasan: ikon, nilai besar, keterangan.
class _Metrik extends StatelessWidget {
  const _Metrik({
    required this.icon,
    required this.nilai,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String nilai;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AdminRadii.controlAll,
      mouseCursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AdminColors.subtle,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: AdminColors.text),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nilai, style: AdminText.statValue),
                  Text(label, style: AdminText.caption),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                LucideIcons300.chevronRight,
                size: 16,
                color: AdminColors.muted,
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Grafik ─────────────────────────

class _PanelStatistik extends StatelessWidget {
  const _PanelStatistik({required this.store});
  final AdminStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.bookingPerHari;
    final hariIni = DateTime(
      store.sekarang.year,
      store.sekarang.month,
      store.sekarang.day,
    );
    final total = data.fold(0, (a, b) => a + b);
    final maks = data.reduce(math.max);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeader(
            title: 'Booking masuk',
            subtitle: '14 hari terakhir · $total booking',
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rupiahShort(store.gmvBulanIni),
                  style: AdminText.panelTitle,
                ),
                Text(
                  'Nilai transaksi ${namaBulan[store.sekarang.month - 1]}',
                  style: AdminText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: Semantics(
              label:
                  'Grafik batang booking per hari, 14 hari terakhir. Total $total, tertinggi $maks per hari.',
              child: BarChart(
                BarChartData(
                  maxY: (maks + 2).toDouble(),
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 2,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AdminColors.line,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: 2,
                        getTitlesWidget: (v, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            v.toInt().toString(),
                            style: AdminText.caption,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (v, meta) {
                          final i = v.toInt();
                          final d = hariIni.subtract(
                            Duration(days: data.length - 1 - i),
                          );
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              i == data.length - 1 ? 'Hari ini' : '${d.day}',
                              style: AdminText.caption,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AdminColors.text,
                      tooltipBorderRadius: AdminRadii.controlAll,
                      getTooltipItem: (group, _, rod, _) {
                        final d = hariIni.subtract(
                          Duration(days: data.length - 1 - group.x),
                        );
                        return BarTooltipItem(
                          '${rod.toY.toInt()} booking\n',
                          AdminText.label.copyWith(color: AdminColors.onInk),
                          children: [
                            TextSpan(
                              text: tanggalPendek(d),
                              style: AdminText.caption.copyWith(
                                color: AdminColors.barSoft,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < data.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: data[i].toDouble(),
                            width: 14,
                            color: data[i] == maks || i == data.length - 1
                                ? AdminColors.ink
                                : AdminColors.barSoft,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(7),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Antrian verifikasi ─────────────────────────

class _PanelAntrian extends StatelessWidget {
  const _PanelAntrian({required this.store});
  final AdminStore store;

  @override
  Widget build(BuildContext context) {
    final daftar = store.verifikasiMenunggu.take(4).toList();
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeader(
            title: 'Antrian verifikasi',
            subtitle:
                'Target ${BookingPolicy.adminVerifyTargetMinutes} menit pada jam kerja',
            trailing: LinkButton(
              label: 'Semua',
              onPressed: () => context.go('/verifikasi'),
            ),
          ),
          const SizedBox(height: 12),
          if (daftar.isEmpty)
            const KosongState(
              icon: LucideIcons300.circleCheck,
              judul: 'Tidak ada bukti bayar menunggu',
              pesan: 'Bukti baru akan muncul di sini.',
            )
          else
            for (final v in daftar)
              _BarisAntrian(v: v, onTap: () => context.go('/verifikasi')),
        ],
      ),
    );
  }
}

class _BarisAntrian extends StatelessWidget {
  const _BarisAntrian({required this.v, required this.onTap});
  final Verifikasi v;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AdminRadii.controlAll,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          Inisial(v.namaPenyewa, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(v.booking.code, style: AdminText.mono),
                    if (v.booking.booking.paidAmount > 0) ...[
                      const SizedBox(width: 6),
                      const Tooltip(
                        message: 'Pelunasan sisa tagihan',
                        child: Icon(
                          LucideIcons300.coins,
                          size: 14,
                          color: AdminColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${v.namaPenyewa} · tagihan ${rupiah(v.sisaTagihan)}',
                  style: AdminText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SlaPill(tenggat: v.tenggat),
        ],
      ),
    ),
  );
}

// ───────────────────────── Booking terbaru ─────────────────────────

class _PanelBookingTerbaru extends StatelessWidget {
  const _PanelBookingTerbaru({required this.store});
  final AdminStore store;

  static const _kolom = [
    Kolom('Kode', flex: 2),
    Kolom('Acara', flex: 4),
    Kolom('Tempat', flex: 3),
    Kolom('Jadwal', flex: 3),
    Kolom('Total', flex: 2, kanan: true),
    Kolom('Status', flex: 3, kanan: true),
  ];

  @override
  Widget build(BuildContext context) {
    // Rapat terdekat yang akan datang lebih dulu.
    final now = DateTime(
      store.sekarang.year,
      store.sekarang.month,
      store.sekarang.day,
    );
    const batal = {
      BookingStatus.cancelled,
      BookingStatus.rejected,
      BookingStatus.expired,
    };
    final daftar =
        store.bookings
            .where(
              (b) => !b.startsAt.isBefore(now) && !batal.contains(b.status),
            )
            .toList()
          ..sort((a, b) {
            final t = a.startsAt.compareTo(b.startsAt);
            return t != 0 ? t : a.startsAt.compareTo(b.startsAt);
          });

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeader(
            title: 'Rapat terdekat',
            subtitle:
                'Booking yang akan berlangsung, urut dari jadwal paling dekat',
            trailing: LinkButton(
              label: 'Semua booking',
              onPressed: () => context.go('/booking'),
            ),
          ),
          const SizedBox(height: 14),
          TabelGeser(
            child: Column(
              children: [
                const TabelHeader(kolom: _kolom),
                for (final b in daftar.take(6))
                  TabelBaris(
                    kolom: _kolom,
                    onTap: () => context.go('/booking?kode=${b.code}'),
                    sel: [
                      Text(b.code, style: AdminText.mono),
                      SelDuaBaris(b.eventName, b.organizationName),
                      SelDuaBaris(b.venue.name, b.room.name),
                      Text(jadwalBooking(b), style: AdminText.table),
                      Text(rupiah(b.total), style: AdminText.tableStrong),
                      Pill.label(store.labelStatus(b)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
