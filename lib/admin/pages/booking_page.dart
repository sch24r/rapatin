import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../data/models.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Grup {
  semua('Semua'),
  perluAdmin('Perlu admin'),
  berjalan('Berjalan'),
  selesai('Selesai'),
  gagal('Batal & gagal');

  const _Grup(this.label);
  final String label;

  static const _berjalan = {
    BookingStatus.menungguKonfirmasi,
    BookingStatus.menungguPembayaran,
    BookingStatus.lunas,
  };

  /// Booking yang dibatalkan setelah lunas dikelompokkan menurut status
  /// refund-nya (`pembatalan.status`), bukan status booking.
  bool cocok(AdminStore s, Booking b) {
    final refund = b.status == BookingStatus.dibatalkan
        ? s.refundUntuk(b.kode)
        : null;
    return switch (this) {
      semua => true,
      perluAdmin =>
        b.status == BookingStatus.menungguVerifikasi ||
            refund?.status == StatusRefund.diproses,
      berjalan => _berjalan.contains(b.status),
      selesai =>
        b.status == BookingStatus.selesai ||
            refund?.status == StatusRefund.selesai,
      gagal =>
        b.status == BookingStatus.ditolak ||
            b.status == BookingStatus.kedaluwarsa ||
            (b.status == BookingStatus.dibatalkan && refund == null),
    };
  }
}

class BookingPage extends StatefulWidget {
  const BookingPage({super.key, this.kodeAwal});

  /// Dibuka dari tautan lain (mis. Beranda): langsung tampilkan detailnya.
  final String? kodeAwal;

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  static const _perHalaman = 10;

  var _grup = _Grup.semua;
  var _cari = '';
  var _halaman = 0;
  final _cariCtrl = TextEditingController();
  final _cariFokus = FocusNode();

  /// Kolom lengkap untuk layar lebar.
  static const _kolom = [
    Kolom('Kode', flex: 2),
    Kolom('Acara & organisasi', flex: 4),
    Kolom('Tempat', flex: 3),
    Kolom('Jadwal', flex: 3),
    Kolom('Peserta', flex: 1, kanan: true),
    Kolom('Total', flex: 2, kanan: true),
    Kolom('Status', flex: 3, kanan: true),
  ];

  /// Kolom ringkas untuk tablet: tempat digabung ke acara, total dan
  /// status ditumpuk, jadi semua informasi tetap terlihat tanpa geser.
  static const _kolomRingkas = [
    Kolom('Kode', flex: 2),
    Kolom('Acara & tempat', flex: 5),
    Kolom('Jadwal', flex: 3),
    Kolom('Total & status', flex: 4, kanan: true),
  ];

  /// Batas lebar isi panel untuk memakai kolom lengkap.
  static const _lebarLengkap = 880.0;

  @override
  void initState() {
    super.initState();
    final kode = widget.kodeAwal;
    if (kode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final b = context
            .read<AdminStore>()
            .bookings
            .where((b) => b.kode == kode)
            .firstOrNull;
        if (b != null && mounted) _buka(b);
      });
    }
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    _cariFokus.dispose();
    super.dispose();
  }

  List<Booking> _hasil(AdminStore s) {
    final q = _cari.toLowerCase();
    return s.bookings
        .where((b) => _grup.cocok(s, b))
        .where(
          (b) =>
              q.isEmpty ||
              b.kode.toLowerCase().contains(q) ||
              b.acara.toLowerCase().contains(q) ||
              b.organisasi.toLowerCase().contains(q) ||
              b.venue.nama.toLowerCase().contains(q),
        )
        .toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
  }

  Future<void> _buka(Booking b) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup detail',
      barrierColor: Colors.black26,
      pageBuilder: (ctx, _, _) => Align(
        alignment: Alignment.centerRight,
        child: _DetailBooking(kode: b.kode),
      ),
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (ctx, anim, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0.15, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(anim),
        child: FadeTransition(opacity: anim, child: child),
      ),
    );
    // Bersihkan ?kode= dari URL setelah detail ditutup.
    if (mounted && widget.kodeAwal != null) context.go('/booking');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final hasil = _hasil(store);
    final jumlahHalaman = (hasil.length / _perHalaman).ceil().clamp(1, 999);
    final halaman = _halaman.clamp(0, jumlahHalaman - 1);
    final tampil = hasil.skip(halaman * _perHalaman).take(_perHalaman).toList();

    // "/" memfokuskan kolom cari (seperti di banyak dasbor web).
    return FokusHalaman(
      onKeyEvent: (node, e) {
        if (e is KeyDownEvent &&
            (e.character == '/' || e.logicalKey == LogicalKeyboardKey.slash) &&
            !_cariFokus.hasFocus) {
          _cariFokus.requestFocus();
          return KeyEventResult.handled;
        }
        if (e is KeyDownEvent &&
            e.logicalKey == LogicalKeyboardKey.escape &&
            _cariFokus.hasFocus) {
          _cariFokus.unfocus();
          node.requestFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'Semua booking',
              subtitle:
                  '${store.bookings.length} booking tercatat. Klik baris untuk melihat rincian biaya.',
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SegmenPil<_Grup>(
                        pilihan: [
                          for (final g in _Grup.values)
                            (
                              g,
                              g == _Grup.semua
                                  ? g.label
                                  : '${g.label} · ${store.bookings.where((b) => g.cocok(store, b)).length}',
                            ),
                        ],
                        nilai: _grup,
                        onChanged: (g) => setState(() {
                          _grup = g;
                          _halaman = 0;
                        }),
                      ),
                      SizedBox(
                        width: 280,
                        child: TextField(
                          controller: _cariCtrl,
                          focusNode: _cariFokus,
                          onChanged: (v) => setState(() {
                            _cari = v.trim();
                            _halaman = 0;
                          }),
                          decoration: InputDecoration(
                            hintText: 'Cari kode, acara, organisasi, tempat',
                            prefixIcon: const Icon(
                              LucideIcons300.search,
                              size: 16,
                            ),
                            suffixIcon: _cari.isEmpty
                                ? const Tooltip(
                                    message: 'Tekan / untuk mencari',
                                    child: _TombolKunci('/'),
                                  )
                                : IconButton(
                                    tooltip: 'Hapus pencarian',
                                    icon: const Icon(
                                      LucideIcons300.x,
                                      size: 16,
                                    ),
                                    onPressed: () => setState(() {
                                      _cariCtrl.clear();
                                      _cari = '';
                                    }),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (tampil.isEmpty)
                    KosongState(
                      icon: LucideIcons300.searchX,
                      judul: 'Tidak ada booking yang cocok',
                      pesan: _cari.isEmpty
                          ? 'Belum ada booking di kelompok ini.'
                          : 'Coba kata kunci lain atau pilih kelompok "Semua".',
                    )
                  else
                    LayoutBuilder(
                      builder: (context, c) {
                        final lengkap = c.maxWidth >= _lebarLengkap;
                        final kolom = lengkap ? _kolom : _kolomRingkas;
                        return TabelGeser(
                          minimum: lengkap ? _lebarLengkap : 600,
                          child: Column(
                            children: [
                              TabelHeader(kolom: kolom),
                              for (final b in tampil)
                                TabelBaris(
                                  kolom: kolom,
                                  onTap: () => _buka(b),
                                  sel: lengkap
                                      ? [
                                          Text(b.kode, style: AdminText.mono),
                                          SelDuaBaris(b.acara, b.organisasi),
                                          SelDuaBaris(
                                            b.venue.nama,
                                            b.room.nama,
                                          ),
                                          SelDuaBaris(
                                            tanggalPendek(b.tanggal),
                                            jamBooking(b),
                                          ),
                                          Text(
                                            '${b.orang}',
                                            style: AdminText.table,
                                          ),
                                          Text(
                                            rupiah(b.total),
                                            style: AdminText.tableStrong,
                                          ),
                                          Pill.label(store.labelStatus(b)),
                                        ]
                                      : [
                                          Text(b.kode, style: AdminText.mono),
                                          SelDuaBaris(
                                            b.acara,
                                            '${b.venue.nama} · ${b.room.nama} · '
                                            '${b.orang} org',
                                          ),
                                          SelDuaBaris(
                                            tanggalPendek(b.tanggal),
                                            jamBooking(b),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                rupiah(b.total),
                                                style: AdminText.tableStrong,
                                              ),
                                              const SizedBox(height: 4),
                                              Pill.label(store.labelStatus(b)),
                                            ],
                                          ),
                                        ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        hasil.isEmpty
                            ? ''
                            : '${halaman * _perHalaman + 1}–${halaman * _perHalaman + tampil.length} dari ${hasil.length}',
                        style: AdminText.caption,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Halaman sebelumnya',
                        onPressed: halaman == 0
                            ? null
                            : () => setState(() => _halaman = halaman - 1),
                        icon: const Icon(LucideIcons300.chevronLeft, size: 18),
                      ),
                      Text(
                        '${halaman + 1} / $jumlahHalaman',
                        style: AdminText.label,
                      ),
                      IconButton(
                        tooltip: 'Halaman berikutnya',
                        onPressed: halaman >= jumlahHalaman - 1
                            ? null
                            : () => setState(() => _halaman = halaman + 1),
                        icon: const Icon(LucideIcons300.chevronRight, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Detail (panel samping) ─────────────────────────

/// Keterangan di bawah angka pendapatan; angkanya dari
/// [AdminStore.pendapatanRapatin].
String _ketPendapatan(AdminStore s, Booking b) {
  if (dibayar(b)) {
    return 'Biaya layanan + fee mitra − kode unik ${rupiah(b.kodeUnik)}';
  }
  final refund = b.status == BookingStatus.dibatalkan
      ? s.refundUntuk(b.kode)
      : null;
  if (refund?.status == StatusRefund.selesai) {
    return 'Hanya biaya layanan (tidak ikut direfund)';
  }
  if (refund != null) return 'Menunggu refund ditransfer';
  return 'Belum ada pembayaran masuk';
}

class _DetailBooking extends StatelessWidget {
  const _DetailBooking({required this.kode});
  final String kode;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final b = store.booking(kode);
    return Material(
      color: AdminColors.panel,
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(AdminRadii.panel),
      ),
      child: SizedBox(
        width: 460,
        height: double.infinity,
        child: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      b.kode,
                      style: AdminText.mono.copyWith(fontSize: 20),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin kode',
                    onPressed: () => salin(context, b.kode),
                    icon: const Icon(LucideIcons300.copy, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons300.x, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Pill.label(store.labelStatus(b)),
              ),
              const SizedBox(height: 16),
              Text(b.acara, style: AdminText.panelTitle),
              Text(b.organisasi, style: AdminText.caption),
              const SizedBox(height: 20),
              Wrap(
                spacing: 28,
                runSpacing: 14,
                children: [
                  InfoItem('Tempat', b.venue.nama),
                  InfoItem('Ruang', b.room.nama),
                  InfoItem('Jadwal', jadwalBooking(b)),
                  InfoItem('Peserta', '${b.orang} orang'),
                ],
              ),
              if (b.catatan != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminColors.subtle,
                    borderRadius: AdminRadii.controlAll,
                  ),
                  child: Text('Catatan: ${b.catatan}', style: AdminText.table),
                ),
              ],
              const SizedBox(height: 24),
              Text('Dibayar penyewa', style: AdminText.label),
              const SizedBox(height: 4),
              RincianRow('Sewa ruang (${b.durasi} jam)', rupiah(b.sewa)),
              RincianRow(
                'Minimum order (${b.orang} × ${rupiah(b.room.minOrderPerOrang)})',
                rupiah(b.minOrder),
              ),
              if (b.diskon > 0)
                RincianRow('Diskon promo', '−${rupiah(b.diskon)}'),
              RincianRow('Biaya layanan', rupiah(Booking.biayaLayanan)),
              RincianRow('Kode unik', '−${rupiah(b.kodeUnik)}'),
              const Divider(height: 16),
              RincianRow('Total', rupiah(b.total), strong: true),
              const SizedBox(height: 20),
              if (dibayar(b)) ...[
                Text('Bagian mitra', style: AdminText.label),
                const SizedBox(height: 4),
                RincianRow('Pendapatan kotor', rupiah(b.kotor)),
                RincianRow('Fee Rapatin', '−${rupiah(Booking.feeMitra)}'),
                const Divider(height: 16),
                RincianRow(
                  'Diteruskan ke mitra',
                  rupiah(b.bersih),
                  strong: true,
                ),
                const SizedBox(height: 20),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AdminColors.subtle,
                  borderRadius: AdminRadii.tileAll,
                ),
                child: Row(
                  children: [
                    const Icon(LucideIcons300.piggyBank, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pendapatan Rapatin', style: AdminText.table),
                          Text(
                            _ketPendapatan(store, b),
                            style: AdminText.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      rupiah(store.pendapatanRapatin(b)),
                      style: AdminText.tableStrong,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tanda tombol keyboard kecil, mis. "/" di kolom cari.
class _TombolKunci extends StatelessWidget {
  const _TombolKunci(this.kunci);
  final String kunci;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    child: Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AdminColors.line, width: 1.5),
      ),
      child: Text(
        kunci,
        style: AdminText.label.copyWith(color: AdminColors.muted),
      ),
    ),
  );
}
