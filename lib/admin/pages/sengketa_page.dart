import '../../core/photo_store.dart';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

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
      ? s.sengketaTerbuka
      : (s.sengketa.where((x) => !x.terbuka).toList()..sort(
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
                '${BookingPolicy.disputeAdminDecideHours} jam sejak laporan. Laporan mitra hanya dicatat.',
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
                        (_Filter.terbuka, 'Terbuka · ${terbuka.length}'),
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
                                  ? 'Tidak ada sengketa terbuka'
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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(s.booking.code, style: AdminText.mono),
          const Spacer(),
          if (s.terbuka)
            SlaPill(tenggat: s.dispute.adminDeadline)
          else
            Pill(
              s.dispute.outcome?.label ?? 'Selesai',
              fg: AdminColors.success,
              bg: AdminColors.successSoft,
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
  String? _galat;

  bool get _dariPenyewa => widget.s.dispute.reporterRole == UserRole.renter;

  List<DisputeOutcome> get _pilihan => _dariPenyewa
      ? const [
          DisputeOutcome.release,
          DisputeOutcome.fullRefund,
          DisputeOutcome.partialRefund,
        ]
      : const [DisputeOutcome.noted, DisputeOutcome.warning];

  /// Bagian bersih mitra: batas refund sebagian.
  int get _bersih {
    final b = widget.s.booking;
    return b.payout?.net ??
        b.roomFee +
            b.minOrderTotal -
            b.discount -
            (b.payout?.partnerFee ?? BookingPolicy.partnerFee);
  }

  @override
  void dispose() {
    _sebagian.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _putuskan() async {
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
        const SizedBox(height: 12),
        _Blok(
          judul: 'Tanggapan mitra',
          isi:
              d.partnerResponse ??
              (_dariPenyewa
                  ? 'Belum menanggapi (batas ${tanggalJam(d.partnerDeadline)}). '
                        'Bila diam, keputusan diambil dari bukti penyewa.'
                  : 'Laporan dari mitra tidak perlu ditanggapi.'),
          bukti: d.partnerEvidencePaths,
        ),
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
