import '../../core/policy/booking_policy.dart';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';
import '../koreksi_rekening.dart';
import '../../domain/account.dart' show RecipientKind;
import '../../domain/bank_account.dart';

enum _Filter { menunggu, selesai }

class RefundPage extends StatefulWidget {
  const RefundPage({super.key});

  @override
  State<RefundPage> createState() => _RefundPageState();
}

class _RefundPageState extends State<RefundPage> {
  var _filter = _Filter.menunggu;
  Refund? _pilih;

  List<Refund> _daftar(AdminStore s) => _filter == _Filter.menunggu
      ? s.refundMenunggu
      : (s.refund.where((r) => r.status == RefundStatus.done).toList()..sort(
          (a, b) => (b.selesaiAt ?? b.cancellation.requestedAt).compareTo(
            a.selesaiAt ?? a.cancellation.requestedAt,
          ),
        ));

  Refund? _aktif(List<Refund> d) {
    if (_pilih != null && d.contains(_pilih)) return _pilih;
    return d.isEmpty ? null : d.first;
  }

  Future<void> _selesaikan(Refund r) async {
    final ref = await mintaReferensi(
      context,
      judul: 'Tandai refund ${r.booking.code} selesai?',
      ringkasan:
          'Pastikan ${rupiah(r.nominal)} sudah ditransfer ke ${r.rekening.bank} ${r.rekening.nomor} a.n. ${r.rekening.atasNama}.',
      tombol: 'Refund selesai',
      akunAwal: context.read<AdminStore>().settings.disbursementAccount,
    );
    if (ref == null || !mounted) return;
    final store = context.read<AdminStore>();
    final ok = await jalankanAksi(
      context,
      () => store.selesaikanRefund(r, ref.reference, ref.sentFrom),
      sukses: 'Refund ${r.booking.code} selesai. Penyewa diberi tahu.',
    );
    if (ok && mounted) setState(() => _pilih = null);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final daftar = _daftar(store);
    final aktif = _aktif(daftar);
    final menunggu = store.refundMenunggu;
    final totalMenunggu = menunggu.fold(0, (s, r) => s + r.nominal);
    final terlambat = menunggu
        .where((r) => r.tenggat.isBefore(store.sekarang))
        .length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Pembatalan & refund',
            subtitle:
                'Penyewa batal sebelum H-1: total dikurangi ${rupiah(BookingPolicy.serviceFee)}. Mitra batal & force majeure: 100%. Transfer paling lama ${BookingPolicy.refundSlaHours} jam sejak diajukan.',
          ),
          BarisRingkas(
            kartu: [
              KartuRingkas(
                LucideIcons300.wallet,
                rupiah(totalMenunggu),
                'Total perlu dikembalikan',
              ),
              KartuRingkas(
                LucideIcons300.users,
                '${menunggu.length}',
                'Penyewa menunggu',
              ),
              KartuRingkas(
                LucideIcons300.triangleAlert,
                '$terlambat',
                'Lewat tenggat',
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
                        (
                          _Filter.menunggu,
                          'Perlu ditransfer · ${store.refundMenunggu.length}',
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
                              judul: _filter == _Filter.menunggu
                                  ? 'Semua refund sudah ditransfer'
                                  : 'Belum ada refund selesai',
                              pesan: 'Pengajuan pembatalan dari penyewa muncul di sini.',
                            )
                          : ListView(
                              children: [
                                for (final r in daftar)
                                  KartuAntrian(
                                    terpilih: r == aktif,
                                    onTap: () => setState(() => _pilih = r),
                                    child: _ItemDaftar(r: r),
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
                        icon: LucideIcons300.undo2,
                        judul: 'Pilih pengajuan',
                        pesan: 'Rincian refund dan rekening tujuan muncul di sini.',
                      ),
                    )
                  : _Detail(r: aktif, onSelesai: () => _selesaikan(aktif)),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _ItemDaftar extends StatelessWidget {
  const _ItemDaftar({required this.r});
  final Refund r;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(r.booking.code, style: AdminText.mono),
          const Spacer(),
          if (r.status == RefundStatus.processing)
            SlaPill(tenggat: r.tenggat)
          else
            const Pill(
              'Selesai',
              fg: AdminColors.success,
              bg: AdminColors.successSoft,
            ),
        ],
      ),
      const SizedBox(height: 6),
      Text(r.namaPenyewa, style: AdminText.tableStrong),
      Text(
        '${r.rekening.ringkas} · diajukan ${waktuLalu(r.diajukan)}',
        style: AdminText.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: 6),
      Text(rupiah(r.nominal), style: AdminText.tableStrong),
    ],
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.r, required this.onSelesai});
  final Refund r;
  final VoidCallback onSelesai;

  @override
  Widget build(BuildContext context) {
    final b = r.booking;
    final store = context.watch<AdminStore>();
    final menunggu = r.status == RefundStatus.processing;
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
              if (menunggu) SlaPill(tenggat: r.tenggat),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Diajukan ${tanggalJam(r.diajukan)} oleh ${r.namaPenyewa} · ${b.organizationName}',
            style: AdminText.caption,
          ),
        ],
      ),
      isi: [
        const SizedBox(height: 20),
        if (!menunggu)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PitaHasil(
              ok: true,
              judul: 'Refund sudah ditransfer',
              pesan:
                  'Ref. ${r.referensi} · ${r.selesaiAt == null ? '-' : tanggalJam(r.selesaiAt!)}',
            ),
          ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AdminColors.subtle,
            borderRadius: AdminRadii.tileAll,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons300.messageSquareQuote,
                size: 18,
                color: AdminColors.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alasan pembatalan', style: AdminText.caption),
                    const SizedBox(height: 2),
                    Text(r.alasan, style: AdminText.body),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, c) {
            final rincian = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Nominal refund', style: AdminText.panelTitle),
                const SizedBox(height: 8),
                RincianRow('Total dibayar penyewa', rupiah(b.total)),
                if (r.nominal < b.total)
                  RincianRow(
                    'Biaya layanan (tidak dikembalikan)',
                    '−${rupiah(b.total - r.nominal)}',
                  )
                else
                  RincianRow(
                    r.forceMajeure
                        ? 'Force majeure'
                        : 'Dibatalkan pihak kafe/admin',
                    'refund penuh',
                  ),
                const Divider(height: 16),
                RincianRow(
                  'Ditransfer ke penyewa',
                  rupiah(r.nominal),
                  strong: true,
                ),
              ],
            );
            final rekening = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Rekening tujuan', style: AdminText.panelTitle),
                const SizedBox(height: 8),
                RekeningCard(
                  bank: r.rekening.bank,
                  nomor: r.rekening.nomor,
                  atasNama: r.rekening.atasNama,
                ),
                const SizedBox(height: 6),
                Text(
                  'Diisi penyewa saat mengajukan pembatalan.',
                  style: AdminText.caption,
                ),
                if (menunggu) ...[
                  const SizedBox(height: 8),
                  KoreksiRekening(
                    kind: RecipientKind.refund,
                    itemId: r.cancellation.id,
                    ownerId: b.booking.renterId,
                    sejak: r.diajukan,
                    lama: BankAccount(
                      bank: r.rekening.bank,
                      accountName: r.rekening.atasNama,
                      accountNumber: r.rekening.nomor,
                    ),
                  ),
                ],
              ],
            );
            if (c.maxWidth < 640) {
              return Column(
                children: [rincian, const SizedBox(height: 20), rekening],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: rincian),
                const SizedBox(width: 24),
                Expanded(child: rekening),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Wrap(
          spacing: 32,
          runSpacing: 14,
          children: [
            InfoItem('Acara', b.eventName),
            InfoItem('Tempat', '${b.venue.name} · ${b.room.name}'),
            InfoItem('Jadwal', jadwalBooking(b)),
          ],
        ),
      ],
      aksi: !menunggu
          ? null
          : BarAksi(
              keterangan:
                  'Transfer ${rupiah(r.nominal)} ke ${r.rekening.bank} '
                  '${r.rekening.nomor} a.n. ${r.rekening.atasNama}, lalu catat '
                  'nomor referensinya.',
              tombol: [
                InkButton(
                  label: 'Tandai sudah ditransfer',
                  icon: LucideIcons300.send,
                  onPressed: onSelesai,
                ),
              ],
            ),
    );
  }
}
