import '../../core/photo_store.dart';
import '../../core/policy/booking_policy.dart';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Filter { menunggu, diproses }

class VerifikasiPage extends StatefulWidget {
  const VerifikasiPage({super.key});

  @override
  State<VerifikasiPage> createState() => _VerifikasiPageState();
}

class _VerifikasiPageState extends State<VerifikasiPage> {
  var _filter = _Filter.menunggu;
  Verifikasi? _pilih;

  List<Verifikasi> _daftar(AdminStore s) => _filter == _Filter.menunggu
      ? s.verifikasiMenunggu
      : (s.verifikasi.where((v) => v.status != StatusAntrian.menunggu).toList()
          ..sort((a, b) => b.diproses!.compareTo(a.diproses!)));

  Verifikasi? _aktif(List<Verifikasi> d) {
    if (_pilih != null && d.contains(_pilih)) return _pilih;
    return d.isEmpty ? null : d.first;
  }

  Future<void> _terima(Verifikasi v) async {
    final store = context.read<AdminStore>();
    final ok = await jalankanAksi(
      context,
      () => store.terimaPembayaran(v),
      sukses: '${v.booking.code} lunas. Penyewa dan mitra diberi tahu.',
    );
    if (ok && mounted) setState(() => _pilih = null);
  }

  Future<void> _tolak(Verifikasi v) async {
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => _DialogTolak(v: v),
    );
    if (alasan == null || !mounted) return;
    final store = context.read<AdminStore>();
    final ok = await jalankanAksi(
      context,
      () => store.tolakPembayaran(v, alasan),
      sukses:
          'Bukti ${v.booking.code} ditolak. Penyewa diminta mengunggah ulang.',
    );
    if (ok && mounted) setState(() => _pilih = null);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final daftar = _daftar(store);
    final aktif = _aktif(daftar);
    final menunggu = store.verifikasiMenunggu;
    final jumlahMenunggu = menunggu.length;
    final sekarang = store.sekarang;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Verifikasi pembayaran',
            subtitle:
                'Cocokkan nominal dan kode unik dengan mutasi rekening QRIS (${store.settings.payeeName}). Target ${BookingPolicy.adminVerifyTargetMinutes} menit pada jam kerja ${BookingPolicy.adminHoursLabel}.',
          ),
          BarisRingkas(
            kartu: [
              KartuRingkas(
                LucideIcons300.receiptText,
                rupiah(menunggu.fold(0, (s, v) => s + v.nominalTransfer)),
                '$jumlahMenunggu bukti menunggu',
              ),
              KartuRingkas(
                LucideIcons300.circleAlert,
                '${menunggu.where((v) => !v.cocok).length}',
                'Nominal tidak cocok',
                bahaya: menunggu.any((v) => !v.cocok),
              ),
              KartuRingkas(
                LucideIcons300.triangleAlert,
                '${menunggu.where((v) => v.tenggat.isBefore(sekarang)).length}',
                'Lewat tenggat',
                bahaya: menunggu.any((v) => v.tenggat.isBefore(sekarang)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: DaftarDetail(
              terbuka: _pilih != null && daftar.contains(_pilih),
              onTutup: () => setState(() => _pilih = null),
              onGeser: (arah) =>
                  setState(() => _pilih = geserPilihan(daftar, aktif, arah)),
              daftar: Panel(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmenPil<_Filter>(
                      pilihan: [
                        (_Filter.menunggu, 'Menunggu · $jumlahMenunggu'),
                        (_Filter.diproses, 'Sudah diproses'),
                      ],
                      nilai: _filter,
                      onChanged: (f) => setState(() {
                        _filter = f;
                        _pilih = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: daftar.isEmpty
                          ? KosongState(
                              icon: LucideIcons300.circleCheck,
                              judul: _filter == _Filter.menunggu
                                  ? 'Semua bukti bayar sudah diverifikasi'
                                  : 'Belum ada yang diproses',
                              pesan: _filter == _Filter.menunggu
                                  ? 'Bukti baru dari penyewa akan muncul di sini.'
                                  : 'Bukti yang diterima atau ditolak tercatat di sini.',
                            )
                          : ListView(
                              children: [
                                for (final v in daftar)
                                  KartuAntrian(
                                    terpilih: v == aktif,
                                    onTap: () => setState(() => _pilih = v),
                                    child: _ItemDaftar(v: v),
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
              detail: aktif == null
                  ? const Panel(
                      child: KosongState(
                        icon: LucideIcons300.receiptText,
                        judul: 'Pilih bukti bayar',
                        pesan: 'Detail dan tombol verifikasi muncul di sini.',
                      ),
                    )
                  : _Detail(
                      key: ValueKey(aktif.booking.code),
                      v: aktif,
                      onTerima: () => _terima(aktif),
                      onTolak: () => _tolak(aktif),
                    ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _ItemDaftar extends StatelessWidget {
  const _ItemDaftar({required this.v});
  final Verifikasi v;

  @override
  Widget build(BuildContext context) {
    final Widget status = switch (v.status) {
      StatusAntrian.menunggu => SlaPill(tenggat: v.tenggat),
      StatusAntrian.selesai => const Pill(
        'Diterima',
        fg: AdminColors.success,
        bg: AdminColors.successSoft,
      ),
      StatusAntrian.ditolak => const Pill(
        'Ditolak',
        fg: AdminColors.danger,
        bg: AdminColors.dangerSoft,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(v.booking.code, style: AdminText.mono),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, child: status),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(v.namaPenyewa, style: AdminText.tableStrong),
        Text(
          '${v.booking.venue.name} · ${tanggalPendek(v.booking.startsAt)}',
          style: AdminText.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(rupiah(v.nominalTransfer), style: AdminText.tableStrong),
            if (!v.cocok)
              Pill(
                'Selisih ${rupiah(v.selisih)}',
                fg: AdminColors.danger,
                bg: AdminColors.dangerSoft,
                icon: LucideIcons300.circleAlert,
              ),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────── Detail ─────────────────────────

class _Detail extends StatefulWidget {
  const _Detail({
    super.key,
    required this.v,
    required this.onTerima,
    required this.onTolak,
  });

  final Verifikasi v;
  final VoidCallback onTerima;
  final VoidCallback onTolak;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  bool _mutasiDicek = false;

  @override
  Widget build(BuildContext context) {
    final v = widget.v;
    final b = v.booking;
    final menunggu = v.status == StatusAntrian.menunggu;
    final store = context.watch<AdminStore>();

    return PanelDetail(
      kepala: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(b.code, style: AdminText.mono.copyWith(fontSize: 20)),
              Pill.label(store.labelStatus(b)),
              if (menunggu) SlaPill(tenggat: v.tenggat),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Diunggah ${waktuLalu(v.diunggah)} oleh ${v.namaPenyewa} · ${b.organizationName}',
            style: AdminText.caption,
          ),
        ],
      ),
      isi: [
        const SizedBox(height: 20),
        if (v.status == StatusAntrian.selesai)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PitaHasil(
              ok: true,
              judul: 'Pembayaran diterima',
              pesan:
                  'Diverifikasi ${tanggalJam(v.diproses!)}. Booking berstatus Lunas.',
            ),
          ),
        if (v.status == StatusAntrian.ditolak)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PitaHasil(
              ok: false,
              judul: 'Bukti ditolak',
              pesan: '${v.alasanTolak} · ${tanggalJam(v.diproses!)}',
            ),
          ),
        LayoutBuilder(
          builder: (context, c) {
            final bukti = _BuktiTransfer(v: v);
            final cocok = _Pencocokan(v: v);
            if (c.maxWidth < 640) {
              return Column(
                children: [cocok, const SizedBox(height: 16), bukti],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 260, child: bukti),
                const SizedBox(width: 20),
                Expanded(child: cocok),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Text('Booking', style: AdminText.panelTitle),
        const SizedBox(height: 12),
        Wrap(
          spacing: 32,
          runSpacing: 14,
          children: [
            InfoItem('Acara', b.eventName),
            InfoItem('Tempat', '${b.venue.name} · ${b.room.name}'),
            InfoItem('Jadwal', jadwalBooking(b)),
            InfoItem('Peserta', '${b.guestCount} orang'),
          ],
        ),
      ],
      aksi: !menunggu
          ? null
          : BarAksi(
              lebarBaris: 760,
              awal: Material(
                color: _mutasiDicek
                    ? AdminColors.successSoft
                    : AdminColors.subtle,
                borderRadius: AdminRadii.tileAll,
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  value: _mutasiDicek,
                  onChanged: (x) => setState(() => _mutasiDicek = x ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: AdminRadii.tileAll,
                  ),
                  title: Text(
                    'Dana ${rupiah(v.nominalTransfer)} dari ${v.bankPengirim} a.n. ${v.namaPengirim} sudah ada di mutasi rekening ${store.settings.payeeName}',
                    style: AdminText.body,
                  ),
                  subtitle: Text(
                    'Wajib dicentang sebelum menerima. Bukti gambar saja tidak cukup.',
                    style: AdminText.caption,
                  ),
                ),
              ),
              tombol: [
                GhostButton(
                  label: 'Tolak bukti',
                  icon: LucideIcons300.x,
                  danger: true,
                  onPressed: widget.onTolak,
                ),
                if (_mutasiDicek)
                  InkButton(
                    label: 'Terima pembayaran',
                    icon: LucideIcons300.check,
                    onPressed: widget.onTerima,
                  )
                else
                  const Tooltip(
                    message: 'Centang pengecekan mutasi dulu',
                    child: InkButton(
                      label: 'Terima pembayaran',
                      icon: LucideIcons300.check,
                      onPressed: null,
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Perbandingan nominal yang seharusnya dibayar vs yang ditransfer.
class _Pencocokan extends StatelessWidget {
  const _Pencocokan({required this.v});
  final Verifikasi v;

  @override
  Widget build(BuildContext context) {
    final b = v.booking;
    // Kode unik MENGURANGI total, jadi 3 digit yang dicocokkan adalah
    // 3 digit terakhir total, bukan kode uniknya.
    final tigaDigit = (b.total % 1000).toString().padLeft(3, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Cocokkan nominal', style: AdminText.panelTitle),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _KotakNominal('Seharusnya dibayar', b.total)),
            const SizedBox(width: 10),
            Expanded(
              child: _KotakNominal(
                'Ditransfer',
                v.nominalTransfer,
                salah: !v.cocok,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        v.cocok
            ? const Pill(
                'Nominal cocok sampai 3 digit terakhir',
                fg: AdminColors.success,
                bg: AdminColors.successSoft,
                icon: LucideIcons300.circleCheck,
                maxLines: 2,
              )
            : Pill(
                v.selisih < 0
                    ? 'Transfer kurang ${rupiah(-v.selisih)} dari tagihan'
                    : 'Transfer lebih ${rupiah(v.selisih)} dari tagihan',
                fg: AdminColors.danger,
                bg: AdminColors.dangerSoft,
                icon: LucideIcons300.circleAlert,
                maxLines: 2,
              ),
        const SizedBox(height: 16),
        Text('Rincian tagihan', style: AdminText.label),
        const SizedBox(height: 4),
        RincianRow('Sewa ruang (${b.hours} jam)', rupiah(b.roomFee)),
        RincianRow(
          'Minimum order (${b.guestCount} × ${rupiah(b.room.minOrderPerPerson)})',
          rupiah(b.minOrderTotal),
        ),
        if (b.discount > 0)
          RincianRow(
            'Diskon promo',
            '−${rupiah(b.discount)}',
            valueColor: AdminColors.success,
          ),
        RincianRow('Biaya layanan', rupiah(b.booking.serviceFee)),
        RincianRow('Kode unik', '−${rupiah(b.uniqueCode)}'),
        const Divider(height: 16),
        RincianRow('Total', rupiah(b.total), strong: true),
        const SizedBox(height: 6),
        Text(
          '3 digit terakhir transfer harus $tigaDigit.',
          style: AdminText.caption,
        ),
      ],
    );
  }
}

class _KotakNominal extends StatelessWidget {
  const _KotakNominal(this.label, this.nominal, {this.salah = false});
  final String label;
  final int nominal;
  final bool salah;

  @override
  Widget build(BuildContext context) {
    final teks = rupiah(nominal);
    // Tebalkan 3 digit terakhir supaya mudah dicocokkan.
    final depan = teks.substring(0, teks.length - 3);
    final belakang = teks.substring(teks.length - 3);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: salah ? AdminColors.dangerSoft : AdminColors.subtle,
        borderRadius: AdminRadii.tileAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AdminText.caption),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: depan),
                  TextSpan(
                    text: belakang,
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      decorationColor: salah
                          ? AdminColors.danger
                          : AdminColors.ink,
                      decorationThickness: 2,
                    ),
                  ),
                ],
              ),
              style: AdminText.bigMoney.copyWith(fontSize: 22),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bukti transfer asli dari Storage; bila berkas tak bisa dibaca, tampilkan
/// rangkuman data transfer.
class _BuktiTransfer extends StatelessWidget {
  const _BuktiTransfer({required this.v});
  final Verifikasi v;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Bukti transfer', style: AdminText.panelTitle),
            ),
            IconButton(
              tooltip: 'Buka ukuran penuh',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SizedBox(
                      width: 340,
                      child: _GambarBukti(v: v, besar: true),
                    ),
                  ),
                ),
              ),
              icon: const Icon(LucideIcons300.maximize2, size: 16),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _GambarBukti(v: v),
      ],
    );
  }
}

class _GambarBukti extends StatelessWidget {
  const _GambarBukti({required this.v, this.besar = false});
  final Verifikasi v;
  final bool besar;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AdminRadii.tileAll,
      child: Image(
        image: photoProvider(v.payment.proofPath),
        fit: BoxFit.contain,
        height: besar ? 520 : 260,
        errorBuilder: (_, _, _) => _Struk(v: v, besar: besar),
      ),
    );
  }
}

class _Struk extends StatelessWidget {
  const _Struk({required this.v, this.besar = false});
  final Verifikasi v;
  final bool besar;

  @override
  Widget build(BuildContext context) {
    final skala = besar ? 1.15 : 1.0;
    return Container(
      padding: EdgeInsets.all(18 * skala),
      decoration: BoxDecoration(
        color: AdminColors.subtle,
        borderRadius: AdminRadii.tileAll,
        border: Border.all(color: AdminColors.line),
      ),
      child: Column(
        children: [
          Container(
            width: 44 * skala,
            height: 44 * skala,
            decoration: const BoxDecoration(
              color: AdminColors.successSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons300.check,
              color: AdminColors.success,
              size: 22 * skala,
            ),
          ),
          const SizedBox(height: 10),
          Text('Transfer berhasil', style: AdminText.bodyStrong),
          Text(
            '${v.bankPengirim} · a.n. ${v.namaPengirim}',
            style: AdminText.caption,
          ),
          const SizedBox(height: 10),
          Text(
            rupiah(v.nominalTransfer),
            style: AdminText.bigMoney.copyWith(fontSize: 22 * skala),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 8),
          _barisStruk('Ke', 'QRIS RAPATIN'),
          _barisStruk(
            'Waktu',
            tanggalJam(v.diunggah.subtract(const Duration(minutes: 4))),
          ),
          _barisStruk('Berita', v.booking.code),
          _barisStruk(
            'Ref',
            'QR${v.booking.uniqueCode}${v.diunggah.day}0${v.nominalTransfer % 97}',
          ),
        ],
      ),
    );
  }

  Widget _barisStruk(String l, String r) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Text(l, style: AdminText.caption),
        const SizedBox(width: 12),
        Expanded(
          child: Text(r, style: AdminText.label, textAlign: TextAlign.right),
        ),
      ],
    ),
  );
}

// ───────────────────────── Dialog tolak ─────────────────────────

class _DialogTolak extends StatefulWidget {
  const _DialogTolak({required this.v});
  final Verifikasi v;

  @override
  State<_DialogTolak> createState() => _DialogTolakState();
}

class _DialogTolakState extends State<_DialogTolak> {
  static const _alasan = [
    'Nominal tidak sesuai tagihan',
    'Dana belum masuk ke mutasi rekening',
    'Bukti tidak terbaca atau terpotong',
    'Bukti untuk booking lain',
  ];

  late String? _pilih = widget.v.cocok ? null : _alasan.first;
  final _catatan = TextEditingController();

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Tolak bukti ${widget.v.booking.code}?',
        style: AdminText.panelTitle,
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Alasan dikirim ke penyewa. Booking kembali ke Menunggu pembayaran dan penyewa bisa mengunggah ulang.',
              style: AdminText.body.copyWith(color: AdminColors.muted),
            ),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: _pilih,
              onChanged: (x) => setState(() => _pilih = x),
              child: Column(
                children: [
                  for (final a in _alasan)
                    RadioListTile<String>(
                      value: a,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(a, style: AdminText.body),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _catatan,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Catatan untuk penyewa (opsional)',
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        GhostButton(label: 'Batal', onPressed: () => Navigator.pop(context)),
        InkButton(
          label: 'Tolak bukti',
          danger: true,
          onPressed: _pilih == null
              ? null
              : () {
                  final c = _catatan.text.trim();
                  Navigator.pop(context, c.isEmpty ? _pilih : '$_pilih. $c');
                },
        ),
      ],
    );
  }
}
