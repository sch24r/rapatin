import '../../core/validators.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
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
    BookingStatus.pendingConfirmation,
    BookingStatus.awaitingPayment,
    BookingStatus.partiallyPaid,
    BookingStatus.paid,
  };

  /// BookingView yang dibatalkan setelah lunas dikelompokkan menurut status
  /// refund-nya (`pembatalan.status`), bukan status booking.
  bool cocok(AdminStore s, BookingView b) {
    final refund = b.status == BookingStatus.cancelled
        ? s.refundUntuk(b.code)
        : null;
    return switch (this) {
      semua => true,
      perluAdmin =>
        b.status == BookingStatus.awaitingVerification ||
            b.status == BookingStatus.partiallyPaid ||
            refund?.status == RefundStatus.processing,
      berjalan => _berjalan.contains(b.status),
      selesai =>
        b.status == BookingStatus.completed ||
            refund?.status == RefundStatus.done,
      gagal =>
        b.status == BookingStatus.rejected ||
            b.status == BookingStatus.expired ||
            (b.status == BookingStatus.cancelled && refund == null),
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
      WidgetsBinding.instance.addPostFrameCallback((_) => _bukaKodeAwal(kode));
    }
  }

  /// Buka detail dari tautan `?kode=`. Pada muat dingin data belum ada, jadi
  /// tunggu muat pertama selesai (berhasil atau gagal) sebelum mencari.
  void _bukaKodeAwal(String kode) {
    if (!mounted) return;
    final store = context.read<AdminStore>();
    if (store.status == StatusMuat.memuat) {
      void tunggu() {
        if (store.status == StatusMuat.memuat) return;
        store.removeListener(tunggu);
        _bukaKodeAwal(kode);
      }

      store.addListener(tunggu);
      return;
    }
    final b = store.booking(kode);
    if (b != null) _buka(b);
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    _cariFokus.dispose();
    super.dispose();
  }

  List<BookingView> _hasil(AdminStore s) {
    final q = _cari.toLowerCase();
    return s.bookings
        .where((b) => _grup.cocok(s, b))
        .where(
          (b) =>
              q.isEmpty ||
              b.code.toLowerCase().contains(q) ||
              b.eventName.toLowerCase().contains(q) ||
              b.organizationName.toLowerCase().contains(q) ||
              b.venue.name.toLowerCase().contains(q),
        )
        .toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  Future<void> _buka(BookingView b) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup detail',
      barrierColor: Colors.black26,
      pageBuilder: (ctx, _, _) => Align(
        alignment: Alignment.centerRight,
        child: _DetailBooking(kode: b.code),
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
                                          Text(b.code, style: AdminText.mono),
                                          SelDuaBaris(
                                            b.eventName,
                                            b.organizationName,
                                          ),
                                          SelDuaBaris(
                                            b.venue.name,
                                            b.room.name,
                                          ),
                                          SelDuaBaris(
                                            tanggalPendek(b.startsAt),
                                            jamBooking(b),
                                          ),
                                          Text(
                                            '${b.guestCount}',
                                            style: AdminText.table,
                                          ),
                                          Text(
                                            rupiah(b.total),
                                            style: AdminText.tableStrong,
                                          ),
                                          Pill.label(store.labelStatus(b)),
                                        ]
                                      : [
                                          Text(b.code, style: AdminText.mono),
                                          SelDuaBaris(
                                            b.eventName,
                                            '${b.venue.name} · ${b.room.name} · '
                                            '${b.guestCount} org',
                                          ),
                                          SelDuaBaris(
                                            tanggalPendek(b.startsAt),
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
String _ketPendapatan(AdminStore s, BookingView b) {
  if (b.isPaid) {
    return 'Biaya layanan + fee mitra − kode unik ${rupiah(b.uniqueCode)}';
  }
  final refund = b.status == BookingStatus.cancelled
      ? s.refundUntuk(b.code)
      : null;
  if (refund?.status == RefundStatus.done) {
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
    if (b == null) return const SizedBox.shrink();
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
                      b.code,
                      style: AdminText.mono.copyWith(fontSize: 20),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin kode',
                    onPressed: () => salin(context, b.code),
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
              Text(b.eventName, style: AdminText.panelTitle),
              Text(b.organizationName, style: AdminText.caption),
              const SizedBox(height: 20),
              Wrap(
                spacing: 28,
                runSpacing: 14,
                children: [
                  InfoItem('Tempat', b.venue.name),
                  InfoItem('Ruang', b.room.name),
                  InfoItem('Jadwal', jadwalBooking(b)),
                  InfoItem('Peserta', '${b.guestCount} orang'),
                ],
              ),
              if (b.booking.notes != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminColors.subtle,
                    borderRadius: AdminRadii.controlAll,
                  ),
                  child: Text(
                    'Catatan: ${b.booking.notes}',
                    style: AdminText.table,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text('Dibayar penyewa', style: AdminText.label),
              const SizedBox(height: 4),
              RincianRow('Sewa ruang (${b.hours} jam)', rupiah(b.roomFee)),
              RincianRow(
                'Minimum order (${b.guestCount} × ${rupiah(b.room.minOrderPerPerson)})',
                rupiah(b.minOrderTotal),
              ),
              if (b.discount > 0)
                RincianRow('Diskon promo', '−${rupiah(b.discount)}'),
              if (b.booking.voucherDiscount > 0)
                RincianRow('Voucher', '−${rupiah(b.booking.voucherDiscount)}'),
              RincianRow('Biaya layanan', rupiah(b.booking.serviceFee)),
              RincianRow('Kode unik', '−${rupiah(b.uniqueCode)}'),
              const Divider(height: 16),
              RincianRow('Total', rupiah(b.total), strong: true),
              const SizedBox(height: 20),
              if (b.booking.paidAmount > 0 &&
                  b.status != BookingStatus.paid &&
                  !b.status.isTerminal)
                _PanelPelunasan(b: b),
              if (b.isPaid) ...[
                Text('Bagian mitra', style: AdminText.label),
                const SizedBox(height: 4),
                RincianRow(
                  'Pendapatan kotor',
                  rupiah(
                    b.payout?.gross ?? b.roomFee + b.minOrderTotal - b.discount,
                  ),
                ),
                RincianRow(
                  'Fee Rapatin',
                  '−${rupiah(b.payout?.partnerFee ?? b.booking.price.partnerFee)}',
                  valueColor: AdminColors.success,
                ),
                const Divider(height: 16),
                RincianRow(
                  'Diteruskan ke mitra',
                  rupiah(
                    b.payout?.net ??
                        b.roomFee +
                            b.minOrderTotal -
                            b.discount -
                            (b.payout?.partnerFee ??
                                b.booking.price.partnerFee),
                  ),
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
              if (store.bisaPindahQris(b)) ...[
                const SizedBox(height: 16),
                GhostButton(
                  label: 'Pindahkan ke QRIS aktif',
                  icon: LucideIcons300.arrowRightLeft,
                  onPressed: () => _pindahQris(context, store, b),
                ),
              ],
              if (b.status == BookingStatus.paid ||
                  b.status == BookingStatus.awaitingPayment ||
                  b.status == BookingStatus.partiallyPaid ||
                  b.status == BookingStatus.awaitingVerification) ...[
                const SizedBox(height: 16),
                GhostButton(
                  label: b.status == BookingStatus.paid
                      ? 'Batalkan · force majeure (refund 100%)'
                      : 'Batalkan booking',
                  icon: LucideIcons300.ban,
                  onPressed: () => _batalkan(context, store, b),
                ),
              ],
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

/// Admin membatalkan booking. Booking lunas = force majeure (refund 100%,
/// tanpa penalti mitra); sebelum lunas = batal biasa tanpa biaya.
Future<void> _batalkan(
  BuildContext context,
  AdminStore store,
  BookingView b,
) async {
  final fm = b.status == BookingStatus.paid || b.booking.paidAmount > 0;
  final ctrl = TextEditingController();
  var coba = false;
  final alasan = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          fm ? 'Force majeure ${b.code}?' : 'Batalkan ${b.code}?',
          style: AdminText.panelTitle,
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fm
                    ? 'Penyewa mendapat refund 100% (${rupiah(b.booking.paidAmount)}) dan mitra tidak dikenai penalti.'
                    : 'Booking dibatalkan tanpa biaya dan slot dibuka kembali.',
                style: AdminText.body,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Alasan (terlihat oleh penyewa dan mitra)',
                  errorText: coba && !Validators.reasonOk(ctrl.text)
                      ? Validators.reasonHint
                      : null,
                ),
              ),
            ],
          ),
        ),
        actions: [
          GhostButton(label: 'Batal', onPressed: () => Navigator.pop(ctx)),
          InkButton(
            label: fm ? 'Batalkan (force majeure)' : 'Batalkan booking',
            icon: LucideIcons300.ban,
            onPressed: () {
              if (Validators.reasonOk(ctrl.text)) {
                Navigator.pop(ctx, ctrl.text.trim());
              } else {
                setState(() => coba = true);
              }
            },
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
  if (alasan == null || !context.mounted) return;
  await jalankanAksi(
    context,
    () => fm ? store.forceMajeure(b, alasan) : store.batalkanBooking(b, alasan),
    sukses: '${b.code} dibatalkan.',
  );
}

/// Pembayaran bertahap: nominal masuk, sisa tagihan, QRIS sisa, koreksi.
class _PanelPelunasan extends StatelessWidget {
  const _PanelPelunasan({required this.b});
  final BookingView b;

  Future<void> _koreksi(
    BuildContext context,
    AdminStore store,
    Verifikasi v,
  ) async {
    final ctrl = TextEditingController(text: '${v.nominalMasuk ?? 0}');
    final maks =
        b.booking.totalAmount - (b.booking.paidAmount - (v.nominalMasuk ?? 0));
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Koreksi nominal', style: AdminText.panelTitle),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Nominal yang benar',
              prefixText: 'Rp ',
              helperText: 'Maksimal ${rupiah(maks)}.',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final x = int.tryParse(
                ctrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              if (x != null && x > 0 && x <= maks) Navigator.pop(ctx, x);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (n == null || !context.mounted) return;
    await jalankanAksi(
      context,
      () => store.koreksiNominal(v, n),
      sukses: 'Nominal dikoreksi menjadi ${rupiah(n)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final bk = b.booking;
    final bayar = [
      for (final v in store.verifikasi)
        if (v.booking.code == b.code && v.status == StatusAntrian.selesai) v,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AdminColors.warningSoft,
          borderRadius: AdminRadii.tileAll,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pembayaran bertahap', style: AdminText.label),
            const SizedBox(height: 6),
            RincianRow('Sudah masuk', rupiah(bk.paidAmount)),
            RincianRow(
              'Sisa tagihan',
              rupiah(bk.remainingAmount),
              strong: true,
            ),
            if (bk.topupAmount != null)
              RincianRow('QRIS sisa terbit', rupiah(bk.topupAmount!)),
            if (bk.paymentDeadline != null)
              RincianRow('Batas pelunasan', tanggalJam(bk.paymentDeadline!)),
            for (final v in bayar)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${tanggalJam(v.diproses ?? v.diunggah)} · ${rupiah(v.nominalMasuk ?? 0)} · ${v.bankPengirim}',
                        style: AdminText.caption,
                      ),
                    ),
                    if (b.status == BookingStatus.partiallyPaid)
                      TextButton(
                        onPressed: () => _koreksi(context, store, v),
                        child: const Text('Koreksi'),
                      ),
                  ],
                ),
              ),
            if (b.status == BookingStatus.partiallyPaid)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'QRIS sisa diterbitkan dari halaman Verifikasi bayar.',
                  style: AdminText.caption,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pindahkan satu booking dari QRIS lama (mis. merchant tutup) ke QRIS aktif.
Future<void> _pindahQris(
  BuildContext context,
  AdminStore store,
  BookingView b,
) async {
  final ctrl = TextEditingController();
  final alasan = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Pindahkan ke QRIS aktif?'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Alasan'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () {
            if (ctrl.text.trim().isEmpty) return;
            Navigator.pop(ctx, ctrl.text.trim());
          },
          child: const Text('Pindahkan'),
        ),
      ],
    ),
  );
  if (alasan == null || !context.mounted) return;
  await jalankanAksi(
    context,
    () => store.pindahkanQris(b, alasan),
    sukses: 'Booking dipindahkan ke QRIS aktif.',
  );
}
