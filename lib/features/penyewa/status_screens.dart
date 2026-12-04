import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/bagikan.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/waktu.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/slip.dart';
import 'payment_screens.dart';

/// 15 & 16 · Status booking, slip reservasi, pembatalan, dan booking final.
class DetailBookingScreen extends StatefulWidget {
  const DetailBookingScreen({super.key, required this.booking});
  final Booking booking;

  @override
  State<DetailBookingScreen> createState() => _DetailBookingScreenState();
}

class _DetailBookingScreenState extends State<DetailBookingScreen> {
  late BookingStatus _status = widget.booking.status;

  /// Waktu tiap tahap terjadi: 0 dibuat, 1 dikonfirmasi mitra, 2 bukti
  /// dikirim, 3 lunas. Tahap yang sudah lewat saat layar dibuka diisi waktu
  /// contoh yang masuk akal; tahap dari panel demo memakai jam sekarang.
  late final List<DateTime?> _waktu = _waktuAwal();

  late bool _final =
      _status == BookingStatus.lunas &&
      _batasBatal != null &&
      _batasBatal!.isBefore(DateTime.now());

  Booking get b => widget.booking.copyWith(status: _status);

  static int _tahap(BookingStatus s) => switch (s) {
    BookingStatus.menungguKonfirmasi ||
    BookingStatus.ditolak ||
    BookingStatus.dibatalkan => 0,
    BookingStatus.menungguPembayaran || BookingStatus.kedaluwarsa => 1,
    BookingStatus.menungguVerifikasi => 2,
    BookingStatus.lunas ||
    BookingStatus.selesai ||
    BookingStatus.refundDiproses ||
    BookingStatus.refundSelesai => 3,
  };

  List<DateTime?> _waktuAwal() {
    DateTime menit(DateTime t) =>
        DateTime(t.year, t.month, t.day, t.hour, t.minute);
    final now = DateTime.now();
    final tahap = _tahap(widget.booking.status);
    final w = List<DateTime?>.filled(4, null);
    w[tahap] = switch (tahap) {
      3 => Demo.lunasContoh(widget.booking),
      2 => now.subtract(const Duration(minutes: 25)),
      1 => now.subtract(const Duration(minutes: 18)),
      _ => now.subtract(const Duration(minutes: 2)),
    };
    // Jarak antartahap: dibuat → 8 mnt → konfirmasi → 38 mnt → bukti → 27 mnt → lunas.
    const jarak = [8, 38, 27];
    for (var i = tahap - 1; i >= 0; i--) {
      w[i] = w[i + 1]!.subtract(Duration(minutes: jarak[i]));
    }
    return [for (final t in w) t == null ? null : menit(t)];
  }

  /// Pindah status dari panel demo; catat waktu tahap yang baru terjadi.
  void _ke(BookingStatus s) => setState(() {
    final t = _tahap(s);
    for (var i = 0; i <= t; i++) {
      _waktu[i] ??= DateTime.now();
    }
    _status = s;
  });

  /// Waktu penyewa mengajukan pembatalan (refund).
  DateTime? _waktuBatal;

  DateTime? get _batasBayar => _waktu[1]?.add(const Duration(hours: 24));

  DateTime? get _batasBatal {
    final lunas = _waktu[3];
    return lunas == null ? null : Demo.batasPembatalan(b, lunas);
  }

  SlipCap? get _cap => switch (_status) {
    BookingStatus.lunas ||
    BookingStatus.selesai => _final ? SlipCap.terkonfirmasi : SlipCap.lunas,
    BookingStatus.menungguKonfirmasi ||
    BookingStatus.menungguPembayaran ||
    BookingStatus.menungguVerifikasi => SlipCap.menunggu,
    _ => null,
  };

  /// Rekening tujuan refund yang diisi penyewa saat mengajukan pembatalan
  /// (`pembatalan.bank_tujuan`, `no_rekening_tujuan`, `nama_rekening_tujuan`).
  RekeningRefund? _rekeningRefund;

  Future<void> _ajukanBatal() async {
    final data = await showModalBottomSheet<RekeningRefund>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FormPembatalan(booking: b),
    );
    if (data == null || !mounted) return;
    _rekeningRefund = data;
    _waktuBatal = DateTime.now();
    _ke(BookingStatus.refundDiproses);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Detail booking'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x32),
        children: [
          KodeHeader(kode: b.kode, status: _status),
          const SizedBox(height: Gap.x16),
          SlipReservasi(booking: b, cap: _cap),
          const SizedBox(height: Gap.x16),
          if (_status == BookingStatus.lunas) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => bagikanKeWhatsApp(context, teksBooking(b)),
                    icon: const Icon(LucideIcons300.share2, size: 18),
                    label: const Text('Bagikan ke WA'),
                  ),
                ),
                const SizedBox(width: Gap.x8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(
                      Routes.kuitansi,
                      arguments: (b, _waktu[3] ?? Demo.lunasContoh(b)),
                    ),
                    icon: const Icon(LucideIcons300.receiptText, size: 18),
                    label: const Text('Kuitansi'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.x16),
          ],
          ..._statusPanel(),
          const SizedBox(height: Gap.x24),
          Text('Status booking', style: AppText.h2),
          const SizedBox(height: Gap.x16),
          ..._timeline(),
          const SizedBox(height: Gap.x24),
          _DemoPanel(children: _demoActions()),
        ],
      ),
    );
  }

  List<Widget> _statusPanel() {
    switch (_status) {
      case BookingStatus.menungguKonfirmasi:
        return const [
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Menunggu konfirmasi mitra',
            message: 'Mitra biasanya membalas dalam 15 menit. Kamu akan dapat notifikasi saat diterima.',
          ),
        ];
      case BookingStatus.menungguPembayaran:
        return [
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Mitra menerima booking',
            message:
                'Bayar penuh lewat QRIS Rapatin sebelum ${tanggalJam(_batasBayar!)} agar slot tidak dilepas.',
          ),
          const SizedBox(height: Gap.x12),
          FilledButton(
            onPressed: () => Navigator.pushNamed(
              context,
              Routes.pembayaran,
              arguments: (b, _batasBayar ?? DateTime.now()),
            ),
            child: const Text('Bayar sekarang'),
          ),
        ];
      case BookingStatus.menungguVerifikasi:
        return const [
          InfoBanner(
            title: 'Bukti sedang diverifikasi',
            message: 'Admin Rapatin mencocokkan nominal dan kode unik. Paling lama 1×24 jam.',
          ),
        ];
      case BookingStatus.lunas when _final:
        return const [
          InfoBanner(
            tone: BannerTone.success,
            icon: LucideIcons300.shieldCheck,
            title: 'Booking final',
            message: 'Masa pembatalan sudah lewat. Tunjukkan slip ini ke kasir saat datang.',
          ),
        ];
      case BookingStatus.lunas:
        return [
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Masa pembatalan',
            message:
                'Bisa dibatalkan sampai ${tanggalJam(_batasBatal!)}. Setelah itu booking final.',
            trailing: Countdown(
              start: sisaWaktu(_batasBatal!),
              style: AppText.monoCode.copyWith(fontSize: 15),
            ),
          ),
          const SizedBox(height: Gap.x12),
          OutlinedButton.icon(
            onPressed: _ajukanBatal,
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(LucideIcons300.calendarX, size: 18),
            label: const Text('Ajukan pembatalan'),
          ),
        ];
      case BookingStatus.selesai:
        return [
          FilledButton.icon(
            onPressed: () =>
                Navigator.pushNamed(context, Routes.rating, arguments: b),
            icon: const Icon(LucideIcons300.star, size: 18),
            label: const Text('Beri rating'),
          ),
        ];
      case BookingStatus.refundDiproses:
        return [
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Refund diproses',
            message:
                '${rupiah(b.total - Booking.biayaLayanan)} ditransfer admin ke '
                '${_rekeningRefund?.ringkas ?? 'rekening yang kamu isi'} '
                'paling lambat 2×24 jam.',
          ),
        ];
      case BookingStatus.refundSelesai:
        return const [
          InfoBanner(
            tone: BannerTone.success,
            title: 'Refund selesai',
            message: 'Dana sudah ditransfer ke rekening tujuan refund. Cek mutasi rekeningmu.',
          ),
        ];
      case BookingStatus.ditolak:
        return const [
          InfoBanner(
            tone: BannerTone.danger,
            title: 'Ditolak mitra',
            message: 'Slot ternyata sudah terpakai. Coba jam lain atau tempat serupa.',
          ),
        ];
      case BookingStatus.kedaluwarsa:
        return const [
          InfoBanner(
            tone: BannerTone.danger,
            title: 'Kedaluwarsa',
            message: 'Pembayaran tidak diterima dalam 24 jam, slot dilepas.',
          ),
        ];
      case BookingStatus.dibatalkan:
        return const [
          InfoBanner(
            tone: BannerTone.danger,
            message: 'Booking ini sudah dibatalkan.',
          ),
        ];
    }
  }

  List<Widget> _timeline() {
    final urut = [
      BookingStatus.menungguKonfirmasi,
      BookingStatus.menungguPembayaran,
      BookingStatus.menungguVerifikasi,
      BookingStatus.lunas,
    ];
    final posisi = switch (_status) {
      BookingStatus.selesai ||
      BookingStatus.refundDiproses ||
      BookingStatus.refundSelesai => 4,
      _ => urut.indexOf(_status).clamp(0, 4),
    };
    String? t(int i) => _waktu[i] == null ? null : tanggalJam(_waktu[i]!);
    final batas = _batasBatal;
    final refund =
        _status == BookingStatus.refundDiproses ||
        _status == BookingStatus.refundSelesai;
    final langkah = [
      ('Booking dibuat', 'Menunggu konfirmasi mitra', t(0)),
      ('Dikonfirmasi mitra', '${b.venue.nama} menerima', t(1)),
      ('Bukti bayar dikirim', 'QRIS Rapatin · ${b.kode}', t(2)),
      ('Lunas', 'Diverifikasi admin Rapatin', t(3)),
      if (refund)
        (
          'Dibatalkan',
          _status == BookingStatus.refundSelesai
              ? 'Refund sudah ditransfer'
              : 'Refund diproses admin',
          _waktuBatal == null ? null : tanggalJam(_waktuBatal!),
        )
      else
        (
          _final ? 'Booking final' : 'Masa pembatalan',
          _final
              ? 'Dana diteruskan ke mitra'
              : batas == null
              ? 'Maks. 2×24 jam setelah lunas'
              : 'Berakhir ${tanggalJam(batas)}',
          null,
        ),
    ];
    // Langkah 0..posisi sudah terjadi; langkah berikutnya sedang ditunggu.
    bool done(int i) => i < 4 ? i <= posisi : (_final || posisi == 4);
    return [
      for (var i = 0; i < langkah.length; i++)
        TimelineStep(
          title: langkah[i].$1,
          subtitle: langkah[i].$2,
          time: done(i) ? langkah[i].$3 : null,
          done: done(i),
          current: !done(i) && i == posisi + 1,
          last: i == langkah.length - 1,
        ),
    ];
  }

  List<Widget> _demoActions() {
    Widget btn(String label, VoidCallback f) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        textStyle: AppText.label,
      ),
      onPressed: f,
      child: Text(label),
    );
    return switch (_status) {
      BookingStatus.menungguKonfirmasi => [
        btn('Mitra menerima', () => _ke(BookingStatus.menungguPembayaran)),
        btn('Mitra menolak', () => _ke(BookingStatus.ditolak)),
      ],
      BookingStatus.menungguPembayaran => [
        btn('Lewat 24 jam', () => _ke(BookingStatus.kedaluwarsa)),
      ],
      BookingStatus.menungguVerifikasi => [
        btn('Admin verifikasi', () => _ke(BookingStatus.lunas)),
        btn(
          'Bukti ditolak',
          () => Navigator.pushNamed(
            context,
            Routes.buktiDitolak,
            arguments: (b, _batasBayar ?? DateTime.now()),
          ),
        ),
      ],
      BookingStatus.lunas => [
        btn(
          _final ? 'Masih masa batal' : 'Masa batal lewat',
          () => setState(() => _final = !_final),
        ),
        btn('Acara selesai', () => _ke(BookingStatus.selesai)),
      ],
      BookingStatus.refundDiproses => [
        btn('Refund selesai', () => _ke(BookingStatus.refundSelesai)),
      ],
      _ => [
        btn(
          'Ulang dari awal',
          () => setState(() {
            _waktu.fillRange(0, 4, null);
            _waktu[0] = DateTime.now();
            _waktuBatal = null;
            _final = false;
            _status = BookingStatus.menungguKonfirmasi;
          }),
        ),
      ],
    };
  }
}

/// Panel kecil untuk presentasi: mensimulasikan kejadian dari mitra/admin.
class _DemoPanel extends StatelessWidget {
  const _DemoPanel({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Gap.x12),
      decoration: BoxDecoration(
        borderRadius: Radii.mdAll,
        border: Border.all(color: AppColors.border),
        color: AppColors.surfaceMuted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SIMULASI DEMO', style: AppText.monoLabel),
          const SizedBox(height: Gap.x8),
          Wrap(spacing: Gap.x8, runSpacing: Gap.x8, children: children),
        ],
      ),
    );
  }
}

/// 17 · Notifikasi Penyewa.
class NotifikasiScreen extends StatelessWidget {
  const NotifikasiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Notifikasi'),
      body: NotifList(
        items: notifPenyewa,
        onTap: (i) => Navigator.pushNamed(
          context,
          i == 4 ? Routes.rating : Routes.detailBooking,
          arguments: i == 4 ? riwayatPenyewa.first : bookingUtama,
        ),
      ),
    );
  }
}

/// Daftar notifikasi (dipakai Penyewa dan Mitra).
class NotifList extends StatelessWidget {
  const NotifList({super.key, required this.items, this.onTap});
  final List<Notif> items;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: Gap.x8),
      itemBuilder: (context, i) {
        final n = items[i];
        final tone = n.tone ?? AppColors.primary;
        return AppCard(
          onTap: onTap == null ? null : () => onTap!(i),
          color: n.baru ? AppColors.card : AppColors.bg,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(
                n.icon,
                size: 40,
                fg: tone,
                bg: tone.withValues(alpha: 0.12),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(n.judul, style: AppText.bodyMedium.semi),
                        ),
                        Text(n.waktu, style: AppText.caption),
                        if (n.baru) ...[
                          const SizedBox(width: 6),
                          const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.danger,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(n.isi, style: AppText.caption.copyWith(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 18 · Rating setelah acara.
class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key, required this.booking});
  final Booking booking;

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _bintang = 0;
  final _tag = <String>{};
  static const _label = [
    '',
    'Kurang',
    'Cukup',
    'Baik',
    'Bagus',
    'Sangat bagus',
  ];

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return Scaffold(
      appBar: const TopBar(title: 'Beri rating'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          AppCard(
            child: Row(
              children: [
                Photo(b.venue.foto, width: 56, height: 56, radius: 12),
                const SizedBox(width: Gap.x12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.venue.nama, style: AppText.h3),
                      Text(
                        b.acara,
                        style: AppText.caption.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x24),
          Text(
            'Bagaimana tempatnya untuk rapat?',
            style: AppText.h2,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Gap.x12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i bintang',
                  iconSize: 36,
                  onPressed: () => setState(() => _bintang = i),
                  icon: Icon(
                    i <= _bintang
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: i <= _bintang ? AppColors.accent : AppColors.neutral,
                  ),
                ),
            ],
          ),
          Text(
            _label[_bintang],
            textAlign: TextAlign.center,
            style: AppText.bodyMedium.tint(AppColors.primary),
          ),
          const SizedBox(height: Gap.x20),
          Text('Yang paling terasa', style: AppText.h3),
          const SizedBox(height: Gap.x8),
          Wrap(
            spacing: Gap.x8,
            runSpacing: Gap.x8,
            children: [
              for (final t in const [
                'Ruang nyaman',
                'Proyektor siap',
                'Makanan enak',
                'Pelayanan ramah',
                'Tepat waktu',
                'Wi-Fi kencang',
              ])
                PillChip(
                  label: t,
                  selected: _tag.contains(t),
                  onTap: () => setState(
                    () => _tag.contains(t) ? _tag.remove(t) : _tag.add(t),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          const LabeledField(
            label: 'Ulasan (opsional)',
            hint: 'Ceritakan pengalaman panitiamu',
            maxLines: 4,
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _bintang == 0
              ? null
              : () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Terima kasih! Ulasanmu membantu panitia lain.',
                      ),
                    ),
                  );
                  Navigator.pop(context);
                },
          child: const Text('Kirim rating'),
        ),
      ),
    );
  }
}

/// Rekening tujuan refund dari form pembatalan.
class RekeningRefund {
  const RekeningRefund({
    required this.bank,
    required this.nomor,
    required this.atasNama,
    this.alasan,
  });

  final String bank;
  final String nomor;
  final String atasNama;
  final String? alasan;

  /// "BCA ••6789 a.n. Alden Pratama"
  String get ringkas =>
      '$bank ••${nomor.length > 4 ? nomor.substring(nomor.length - 4) : nomor} a.n. $atasNama';
}

/// Lembar pengajuan pembatalan: rincian dana kembali + rekening tujuan.
class FormPembatalan extends StatefulWidget {
  const FormPembatalan({super.key, required this.booking});
  final Booking booking;

  @override
  State<FormPembatalan> createState() => _FormPembatalanState();
}

class _FormPembatalanState extends State<FormPembatalan> {
  static const _alasanUmum = [
    'Acara diundur',
    'Peserta berkurang',
    'Pindah tempat',
    'Lainnya',
  ];

  final _form = GlobalKey<FormState>();
  final _nomor = TextEditingController();
  final _nama = TextEditingController();
  String? _bank;
  String? _alasan;
  bool _cobaKirim = false;

  @override
  void dispose() {
    _nomor.dispose();
    _nama.dispose();
    super.dispose();
  }

  bool get _ewallet =>
      const {'GoPay', 'OVO', 'DANA', 'ShopeePay'}.contains(_bank);

  void _kirim() {
    setState(() => _cobaKirim = true);
    final valid = _form.currentState!.validate();
    if (!valid || _bank == null) return;
    Navigator.pop(
      context,
      RekeningRefund(
        bank: _bank!,
        nomor: _nomor.text.trim(),
        atasNama: _nama.text.trim(),
        alasan: _alasan,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x24),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Batalkan booking ${b.kode}?', style: AppText.h2),
              const SizedBox(height: Gap.x8),
              Text(
                'Slot di ${b.venue.nama} akan dilepas. Admin Rapatin mentransfer '
                'dana kembali paling lambat 2×24 jam ke rekening di bawah.',
                style: AppText.body.muted,
              ),
              const SizedBox(height: Gap.x16),
              Container(
                padding: const EdgeInsets.all(Gap.x16),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: Radii.mdAll,
                ),
                child: Column(
                  children: [
                    PriceRow('Dibayar', rupiah(b.total)),
                    PriceRow(
                      'Biaya layanan (tidak kembali)',
                      '−${rupiah(Booking.biayaLayanan)}',
                    ),
                    PriceRow(
                      'Dana kembali',
                      rupiah(b.total - Booking.biayaLayanan),
                      total: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Gap.x20),
              Text('Alasan (opsional)', style: AppText.bodyMedium),
              const SizedBox(height: Gap.x8),
              Wrap(
                spacing: Gap.x8,
                runSpacing: Gap.x8,
                children: [
                  for (final a in _alasanUmum)
                    PillChip(
                      label: a,
                      selected: _alasan == a,
                      onTap: () =>
                          setState(() => _alasan = _alasan == a ? null : a),
                    ),
                ],
              ),
              const SizedBox(height: Gap.x20),
              Text('Refund ke', style: AppText.bodyMedium),
              const SizedBox(height: Gap.x8),
              Wrap(
                spacing: Gap.x8,
                runSpacing: Gap.x8,
                children: [
                  for (final bank in daftarBank)
                    PillChip(
                      label: bank,
                      selected: _bank == bank,
                      onTap: () => setState(() => _bank = bank),
                    ),
                ],
              ),
              if (_cobaKirim && _bank == null) ...[
                const SizedBox(height: 6),
                Text(
                  'Pilih bank atau e-wallet tujuan refund.',
                  style: AppText.caption.tint(AppColors.danger),
                ),
              ],
              const SizedBox(height: Gap.x16),
              _FieldValidasi(
                label: _ewallet ? 'Nomor HP e-wallet' : 'Nomor rekening',
                hint: _ewallet ? '08xxxxxxxxxx' : 'Hanya angka',
                icon: LucideIcons300.creditCard,
                controller: _nomor,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(20),
                ],
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Wajib diisi.';
                  if (!RegExp(r'^[0-9]{8,20}$').hasMatch(t)) {
                    return 'Isi 8–20 angka, tanpa spasi atau titik.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: Gap.x16),
              _FieldValidasi(
                label: 'Atas nama',
                hint: 'Sesuai buku tabungan atau akun e-wallet',
                icon: LucideIcons300.user,
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v ?? '').trim().length < 3
                    ? 'Tulis nama pemilik rekening.'
                    : null,
              ),
              const SizedBox(height: Gap.x24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: _kirim,
                child: const Text('Ya, batalkan booking'),
              ),
              const SizedBox(height: Gap.x8),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tetap booking'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Field berlabel dengan validator (untuk form pembatalan).
class _FieldValidasi extends StatelessWidget {
  const _FieldValidasi({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.bodyMedium),
      const SizedBox(height: Gap.x8),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        style: AppText.body.copyWith(fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 20),
        ),
      ),
    ],
  );
}
