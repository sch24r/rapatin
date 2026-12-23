import '../../core/photo_store.dart';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';
import '../koreksi_rekening.dart';
import '../../domain/account.dart' show RecipientKind;

enum _Filter { terbuka, selesai }

/// Sengketa: laporan masalah dari penyewa (menahan dana mitra) dan mitra
/// (hanya dicatat). Tenggat dari `BookingPolicy`.
class SengketaPage extends StatefulWidget {
  const SengketaPage({super.key});

  @override
  State<SengketaPage> createState() => _SengketaPageState();
}

class _SengketaPageState extends State<SengketaPage> {
  var _filter = _Filter.terbuka;
  Sengketa? _pilih;

  List<Sengketa> _daftar(AdminStore s) => _filter == _Filter.terbuka
      ? s.sengketaPerluTindakan
      : (s.sengketa.where((x) => !x.perluTindakan).toList()..sort(
          (a, b) => (b.dispute.resolvedAt ?? b.dispute.openedAt).compareTo(
            a.dispute.resolvedAt ?? a.dispute.openedAt,
          ),
        ));

  Sengketa? _aktif(List<Sengketa> d) {
    if (_pilih != null && d.contains(_pilih)) return _pilih;
    return d.isEmpty ? null : d.first;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final daftar = _daftar(store);
    final aktif = _aktif(daftar);
    final terbuka = store.sengketaTerbuka;
    final sekarang = store.sekarang;
    final terlambat = terbuka
        .where((s) => s.dispute.adminDeadline.isBefore(sekarang))
        .length;
    final ditahan = terbuka
        .where((s) => s.dispute.reporterRole == UserRole.renter)
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Sengketa',
            subtitle:
                'Mitra menanggapi ${BookingPolicy.disputePartnerRespondHours} jam, admin memutuskan '
                '${BookingPolicy.disputeAdminDecideHours} jam sejak laporan. Laporan mitra: dicatat, peringatan, atau ganti rugi.',
          ),
          BarisRingkas(
            kartu: [
              KartuRingkas(
                LucideIcons300.shieldAlert,
                '${terbuka.length}',
                'Sengketa terbuka',
              ),
              KartuRingkas(
                LucideIcons300.lock,
                '$ditahan',
                'Dana mitra ditahan',
              ),
              KartuRingkas(
                LucideIcons300.triangleAlert,
                '$terlambat',
                'Lewat tenggat keputusan',
                bahaya: terlambat > 0,
              ),
              KartuRingkas(
                LucideIcons300.receiptText,
                '${store.gantiRugiMenunggu.length}',
                'Bukti ganti rugi menunggu',
                bahaya: store.gantiRugiMenunggu.isNotEmpty,
              ),
              KartuRingkas(
                LucideIcons300.userX,
                '${store.gantiRugiMenunggak.length}',
                'Ganti rugi menunggak',
                bahaya: store.gantiRugiMenunggak.isNotEmpty,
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
                        (
                          _Filter.terbuka,
                          'Perlu tindakan · ${store.sengketaPerluTindakan.length}',
                        ),
                        (_Filter.selesai, 'Selesai'),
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
                              judul: _filter == _Filter.terbuka
                                  ? 'Tidak ada sengketa yang perlu ditindak'
                                  : 'Belum ada sengketa selesai',
                              pesan: 'Laporan masalah dari penyewa atau mitra muncul di sini.',
                            )
                          : ListView(
                              children: [
                                for (final s in daftar)
                                  KartuAntrian(
                                    terpilih: s == aktif,
                                    onTap: () => setState(() => _pilih = s),
                                    child: _Item(s: s),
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
                        icon: LucideIcons300.shieldAlert,
                        judul: 'Pilih sengketa',
                        pesan:
                            'Bukti kedua pihak dan keputusan muncul di sini.',
                      ),
                    )
                  : _Detail(key: ValueKey(aktif.dispute.id), s: aktif),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

String _pelapor(Sengketa s) =>
    s.dispute.reporterRole == UserRole.renter ? 'Penyewa' : 'Mitra';

class _Item extends StatelessWidget {
  const _Item({required this.s});
  final Sengketa s;

  Widget _statusPil() {
    if (s.terbuka) return SlaPill(tenggat: s.dispute.adminDeadline);
    if (s.menungguVerifikasiGantiRugi) {
      return const Pill(
        'Bukti menunggu',
        fg: AdminColors.warning,
        bg: AdminColors.warningSoft,
      );
    }
    if (s.gantiRugiMenunggak) {
      return const Pill(
        'Menunggak',
        fg: AdminColors.danger,
        bg: AdminColors.dangerSoft,
      );
    }
    return Pill(
      s.dispute.outcome?.label ?? 'Selesai',
      fg: AdminColors.success,
      bg: AdminColors.successSoft,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(s.booking.code, style: AdminText.mono),
          const SizedBox(width: 8),
          // Pil bisa panjang (mis. "Ganti rugi dibebankan"); biarkan memendek.
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: _statusPil()),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text('Dilaporkan ${_pelapor(s)}', style: AdminText.tableStrong),
      Text(
        s.dispute.description,
        style: AdminText.caption,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: 4),
      Text(
        '${s.booking.venue.name} · ${waktuLalu(s.dispute.openedAt)}',
        style: AdminText.caption,
      ),
    ],
  );
}

class _Detail extends StatefulWidget {
  const _Detail({super.key, required this.s});
  final Sengketa s;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  late DisputeOutcome _hasil = _pilihan.first;
  final _sebagian = TextEditingController();
  final _catatan = TextEditingController();
  final _gantiRugi = TextEditingController();
  String? _galat;

  bool get _dariPenyewa => widget.s.dispute.reporterRole == UserRole.renter;

  List<DisputeOutcome> get _pilihan => _dariPenyewa
      ? const [
          DisputeOutcome.release,
          DisputeOutcome.fullRefund,
          DisputeOutcome.partialRefund,
        ]
      : const [
          DisputeOutcome.noted,
          DisputeOutcome.warning,
          DisputeOutcome.damages,
        ];

  /// Batas refund sebagian: bagian bersih mitra, tak melebihi yang dibayar
  /// penyewa (dengan voucher, bagian mitra bisa lebih besar).
  int get _bersih {
    final b = widget.s.booking;
    final net =
        b.payout?.net ??
        b.roomFee +
            b.minOrderTotal -
            b.discount -
            (b.payout?.partnerFee ?? BookingPolicy.partnerFee);
    final dibayar = b.booking.paidAmount;
    return net < dibayar ? net : dibayar;
  }

  @override
  void dispose() {
    _sebagian.dispose();
    _catatan.dispose();
    _gantiRugi.dispose();
    super.dispose();
  }

  Future<void> _putuskan() async {
    final d = widget.s.dispute;
    if (d.reporterRole == UserRole.renter &&
        d.partnerRespondedAt == null &&
        !DateTime.now().isAfter(d.partnerDeadline)) {
      setState(
        () => _galat =
            'Tunggu mitra menanggapi atau tenggat ${tanggalJam(d.partnerDeadline)} lewat.',
      );
      return;
    }
    int? sebagian;
    if (_hasil == DisputeOutcome.partialRefund) {
      sebagian = angkaDariTeks(_sebagian.text);
      if (sebagian == null || sebagian <= 0 || sebagian > _bersih) {
        setState(
          () => _galat =
              'Isi nominal 1–${rupiah(_bersih)} (maks. bagian bersih mitra).',
        );
        return;
      }
    }
    int? gantiRugi;
    if (_hasil == DisputeOutcome.damages) {
      gantiRugi = angkaDariTeks(_gantiRugi.text);
      final maks = d.damagesRequested ?? BookingPolicy.maxDamages;
      if (gantiRugi == null || gantiRugi <= 0 || gantiRugi > maks) {
        setState(() => _galat = 'Isi ganti rugi 1–${rupiah(maks)}.');
        return;
      }
    }
    if (_catatan.text.trim().isEmpty) {
      setState(() => _galat = 'Catatan keputusan wajib diisi.');
      return;
    }
    setState(() => _galat = null);
    final store = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => store.putuskanSengketa(
        widget.s,
        _hasil,
        sebagian: sebagian,
        catatan: _catatan.text.trim(),
        gantiRugi: gantiRugi,
      ),
      sukses:
          'Keputusan ${widget.s.booking.code} dicatat. Kedua pihak diberi tahu.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final d = s.dispute;
    final b = s.booking;
    final store = context.watch<AdminStore>();
    final penalti = store.penaltyCounts[b.venue.partnerId] ?? 0;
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
              if (s.terbuka) SlaPill(tenggat: d.adminDeadline),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Dilaporkan ${_pelapor(s)} ${waktuLalu(d.openedAt)} · ${b.venue.name}',
            style: AdminText.caption,
          ),
        ],
      ),
      isi: [
        const SizedBox(height: 20),
        if (!s.terbuka)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PitaHasil(
              ok: true,
              judul: d.outcome?.label ?? 'Selesai',
              pesan:
                  '${d.adminNote ?? '—'} · ${d.resolvedAt == null ? '' : tanggalJam(d.resolvedAt!)}'
                  '${d.partialRefundAmount == null ? '' : ' · refund ${rupiah(d.partialRefundAmount!)}'}',
            ),
          ),
        _Blok(
          judul: 'Laporan ${_pelapor(s)}',
          isi: d.description,
          bukti: d.evidencePaths,
        ),
        if (!s.terbuka &&
            b.cancellation != null &&
            b.cancellation!.hasRefund) ...[
          const SizedBox(height: 12),
          _PetunjukRefund(booking: b),
        ],
        const SizedBox(height: 12),
        if (_dariPenyewa)
          _Blok(
            judul: 'Tanggapan mitra',
            isi:
                d.partnerResponse ??
                'Belum menanggapi (batas ${tanggalJam(d.partnerDeadline)}). '
                    'Bila diam, keputusan diambil dari bukti penyewa.',
            bukti: d.partnerEvidencePaths,
          )
        else ...[
          _Blok(
            judul: 'Tanggapan penyewa',
            isi:
                d.renterResponse ??
                'Belum menanggapi (batas ${tanggalJam(d.partnerDeadline)}). '
                    'Bila diam, keputusan diambil dari bukti mitra.',
            bukti: d.renterEvidencePaths,
          ),
          if (d.damagesRequested != null) ...[
            const SizedBox(height: 8),
            Text(
              'Mitra meminta ganti rugi ${rupiah(d.damagesRequested!)}.',
              style: AdminText.caption,
            ),
          ],
        ],
        if (d.hasDamages) ...[
          const SizedBox(height: 16),
          _PanelGantiRugi(s: s),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 32,
          runSpacing: 14,
          children: [
            InfoItem('Acara', b.eventName),
            InfoItem('Jadwal', jadwalBooking(b)),
            InfoItem('Penyewa', '${b.renterName} · ${b.organizationName}'),
            InfoItem('Total dibayar', rupiah(b.total)),
            InfoItem('Bagian bersih mitra', rupiah(_bersih)),
            InfoItem(
              'Peringatan penyewa',
              store.penyewaBermasalah(b.booking.renterId)
                  ? '${store.peringatanPenyewa(b.booking.renterId)} · penyewa bermasalah'
                  : '${store.peringatanPenyewa(b.booking.renterId)}',
            ),
            InfoItem(
              'Penalti mitra',
              penalti >= AdminPolicy.penaltyWarning
                  ? '$penalti · perlu peringatan'
                  : '$penalti',
            ),
          ],
        ),
        if (s.terbuka) ...[
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 16),
          Text('Keputusan', style: AdminText.panelTitle),
          const SizedBox(height: 10),
          SegmenPil<DisputeOutcome>(
            pilihan: [for (final o in _pilihan) (o, o.label)],
            nilai: _hasil,
            onChanged: (o) => setState(() => _hasil = o),
          ),
          if (_hasil == DisputeOutcome.damages) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _gantiRugi,
              keyboardType: TextInputType.number,
              inputFormatters: const [RupiahInputFormatter()],
              decoration: InputDecoration(
                prefixText: 'Rp',
                labelText:
                    'Nominal ganti rugi (maks. ${rupiah(d.damagesRequested ?? BookingPolicy.maxDamages)})',
              ),
            ),
          ],
          if (_hasil == DisputeOutcome.partialRefund) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _sebagian,
              keyboardType: TextInputType.number,
              inputFormatters: const [RupiahInputFormatter()],
              decoration: InputDecoration(
                prefixText: 'Rp',
                labelText: 'Nominal refund (maks. ${rupiah(_bersih)})',
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _catatan,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan keputusan (terlihat oleh kedua pihak)',
            ),
          ),
          if (_galat != null) ...[
            const SizedBox(height: 8),
            Text(
              _galat!,
              style: AdminText.caption.copyWith(color: AdminColors.danger),
            ),
          ],
          const SizedBox(height: 8),
          Text(switch (_hasil) {
            DisputeOutcome.release =>
              'Dana siap dicairkan ke mitra. Tidak ada refund.',
            DisputeOutcome.fullRefund => 'Penyewa menerima 100% total dibayar. Payout dibatalkan dan mitra mendapat 1 penalti.',
            DisputeOutcome.partialRefund => 'Refund diambil dari bagian bersih mitra; sisanya dicairkan. Mitra mendapat 1 penalti.',
            DisputeOutcome.noted => 'Hanya dicatat. Tidak ada uang bergerak.',
            DisputeOutcome.warning => 'Dicatat dan peringatan dikirim ke penyewa. Tidak ada uang bergerak.',
            DisputeOutcome.damages => 'Penyewa diminta membayar ganti rugi lewat QRIS, lalu diteruskan ke mitra, dan mendapat 1 peringatan.',
          }, style: AdminText.caption),
        ],
      ],
      aksi: !s.terbuka
          ? null
          : BarAksi(
              keterangan: 'Keputusan tidak dapat diubah setelah dikirim.',
              tombol: [
                InkButton(
                  label: 'Putuskan sengketa',
                  icon: LucideIcons300.gavel,
                  onPressed: _putuskan,
                ),
              ],
            ),
    );
  }
}

class _Blok extends StatelessWidget {
  const _Blok({required this.judul, required this.isi, required this.bukti});
  final String judul;
  final String isi;
  final List<String> bukti;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AdminColors.subtle,
      borderRadius: AdminRadii.tileAll,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(judul, style: AdminText.caption),
        const SizedBox(height: 2),
        Text(isi, style: AdminText.body),
        if (bukti.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in bukti)
                InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      child: InteractiveViewer(
                        child: Image(
                          image: photoProvider(p),
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(p.split('/').last),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image(
                      image: photoProvider(p),
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Pill(
                        p.split('/').last,
                        fg: AdminColors.muted,
                        bg: AdminColors.panel,
                        icon: LucideIcons300.image,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

/// Ganti rugi dari keputusan sengketa: verifikasi bukti bayar penyewa, teruskan
/// ke mitra, atau bebaskan (admin). Tenggat 3 hari; lewat = blokir booking baru.
class _PanelGantiRugi extends StatefulWidget {
  const _PanelGantiRugi({required this.s});
  final Sengketa s;

  @override
  State<_PanelGantiRugi> createState() => _PanelGantiRugiState();
}

class _PanelGantiRugiState extends State<_PanelGantiRugi> {
  final _nominal = TextEditingController();
  final _alasan = TextEditingController();
  final _ref = TextEditingController();
  final _bebas = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _nominal.dispose();
    _alasan.dispose();
    _ref.dispose();
    _bebas.dispose();
    super.dispose();
  }

  Future<void> _jalan(Future<void> Function(AdminStore) aksi, String ok) async {
    final store = context.read<AdminStore>();
    await jalankanAksi(context, () => aksi(store), sukses: ok);
  }

  Future<void> _pindahQris() async {
    final ctrl = TextEditingController();
    final alasan = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pindahkan ganti rugi ke QRIS aktif?'),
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
    if (alasan == null || !mounted) return;
    final st = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => st.pindahkanQrisGanti(widget.s, alasan),
      sukses: 'Ganti rugi dipindahkan ke QRIS aktif.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final d = s.dispute;
    final store = context.watch<AdminStore>();
    // Sengketa diambil ulang dari store supaya status terbaru tampil.
    final b =
        store.bookings
            .where((x) => x.booking.id == s.booking.booking.id)
            .firstOrNull ??
        s.booking;
    final terkini = b.disputes.where((x) => x.id == d.id).firstOrNull ?? d;
    final bukti = b.damagesPayments.where((p) => p.disputeId == d.id).toList();
    final menunggu = bukti
        .where((p) => p.status == PaymentStatus.pending)
        .firstOrNull;
    final status = terkini.damagesWaivedAt != null
        ? 'Dibebaskan'
        : terkini.damagesRemaining <= 0
        ? (terkini.damagesForwardedAt != null
              ? 'Lunas · diteruskan ke mitra'
              : 'Lunas · belum diteruskan')
        : terkini.damagesOverdueAt != null
        ? 'Menunggak · penyewa diblokir booking baru'
        : 'Menunggu pembayaran';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AdminColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ganti rugi · $status', style: AdminText.panelTitle),
          const SizedBox(height: 6),
          Text(
            '${rupiah(terkini.damagesPaid)} dari ${rupiah(terkini.damagesAmount!)} · '
            'tenggat ${tanggalJam(terkini.damagesDueAt!)}',
            style: AdminText.caption,
          ),
          if (terkini.damagesRemaining > 0 &&
              menunggu == null &&
              store.qrisAktif != null &&
              terkini.damagesQrisVersionId != null &&
              terkini.damagesQrisVersionId != store.qrisAktif!.id) ...[
            const SizedBox(height: 8),
            GhostButton(
              label: 'Pindahkan ke QRIS aktif',
              icon: LucideIcons300.arrowRightLeft,
              onPressed: () => _pindahQris(),
            ),
          ],
          if (menunggu != null) ...[
            const SizedBox(height: 12),
            Text(
              'Bukti dari ${menunggu.senderAccountName} (${menunggu.senderBank}) menunggu verifikasi.',
              style: AdminText.body,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nominal,
              keyboardType: TextInputType.number,
              inputFormatters: const [RupiahInputFormatter()],
              decoration: InputDecoration(
                prefixText: 'Rp',
                labelText:
                    'Nominal masuk (maks. ${rupiah(terkini.damagesRemaining)})',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _alasan,
              decoration: const InputDecoration(
                labelText: 'Alasan (bila ditolak)',
              ),
            ),
            if (_galat != null)
              Text(
                _galat!,
                style: AdminText.caption.copyWith(color: AdminColors.danger),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                InkButton(
                  label: 'Terima',
                  onPressed: () {
                    final n = angkaDariTeks(_nominal.text);
                    if (n == null || n <= 0 || n > terkini.damagesRemaining) {
                      setState(
                        () => _galat =
                            'Isi nominal 1–${rupiah(terkini.damagesRemaining)}.',
                      );
                      return;
                    }
                    setState(() => _galat = null);
                    _jalan(
                      (st) => st.terimaGantiRugi(menunggu, n),
                      'Pembayaran ganti rugi diterima.',
                    );
                  },
                ),
                const SizedBox(width: 8),
                InkButton(
                  label: 'Tolak',
                  onPressed: () {
                    if (_alasan.text.trim().isEmpty) {
                      setState(() => _galat = 'Isi alasan penolakan.');
                      return;
                    }
                    setState(() => _galat = null);
                    _jalan(
                      (st) => st.tolakGantiRugi(menunggu, _alasan.text.trim()),
                      'Bukti ditolak.',
                    );
                  },
                ),
              ],
            ),
          ],
          if (terkini.damagesWaivedAt == null &&
              terkini.damagesRemaining <= 0 &&
              terkini.damagesForwardedAt == null) ...[
            const SizedBox(height: 12),
            Text(
              'Rekening mitra (terkunci saat keputusan)',
              style: AdminText.label,
            ),
            Text(
              terkini.damagesRecipient?.masked ?? '—',
              style: AdminText.body,
            ),
            const SizedBox(height: 6),
            KoreksiRekening(
              kind: RecipientKind.damages,
              itemId: terkini.id,
              ownerId: s.booking.venue.partnerId,
              sejak: terkini.resolvedAt ?? terkini.openedAt,
              lama: terkini.damagesRecipient,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ref,
              decoration: const InputDecoration(
                labelText: 'Referensi transfer ke mitra',
              ),
            ),
            const SizedBox(height: 8),
            InkButton(
              label: 'Teruskan ke mitra (tanpa fee)',
              onPressed: () {
                if (_ref.text.trim().length < 4) {
                  setState(() => _galat = 'Isi referensi transfer.');
                  return;
                }
                _jalan(
                  (st) => st.teruskanGantiRugi(s, _ref.text.trim()),
                  'Ganti rugi diteruskan ke mitra.',
                );
              },
            ),
          ],
          if (!terkini.damagesSettled) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _bebas,
              decoration: const InputDecoration(labelText: 'Alasan pembebasan'),
            ),
            const SizedBox(height: 8),
            InkButton(
              label: 'Bebaskan ganti rugi',
              onPressed: () {
                if (_bebas.text.trim().isEmpty) {
                  setState(() => _galat = 'Isi alasan pembebasan.');
                  return;
                }
                _jalan(
                  (st) => st.bebaskanGantiRugi(s, _bebas.text.trim()),
                  'Ganti rugi dibebaskan.',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Refund dari keputusan sengketa dijalankan di halaman Refund (dua langkah:
/// penyewa mengisi rekening, lalu admin mentransfer dan mencatat referensi).
class _PetunjukRefund extends StatelessWidget {
  const _PetunjukRefund({required this.booking});
  final BookingView booking;

  @override
  Widget build(BuildContext context) {
    final c = booking.cancellation!;
    final selesai = c.status == RefundStatus.done;
    final butuhRekening = (c.refundAccountNumber ?? '').isEmpty;
    final pesan = selesai
        ? 'Refund ${rupiah(c.refundAmount)} sudah ditransfer (ref. ${c.transferReference ?? '-'}).'
        : butuhRekening
        ? 'Refund ${rupiah(c.refundAmount)} menunggu penyewa mengisi rekening tujuan.'
        : 'Rekening penyewa sudah ada. Transfer ${rupiah(c.refundAmount)} dan catat referensinya di halaman Refund.';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AdminColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(child: Text(pesan, style: AdminText.body)),
          if (!selesai)
            GhostButton(
              label: 'Buka Refund',
              icon: LucideIcons300.arrowRight,
              onPressed: () => context.go('/refund'),
            ),
        ],
      ),
    );
  }
}
