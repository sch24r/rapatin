import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/format.dart';
import '../../data/models.dart';
import '../admin_data.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Filter { menunggu, selesai }

class RefundPage extends StatefulWidget {
  const RefundPage({super.key});

  @override
  State<RefundPage> createState() => _RefundPageState();
}

class _RefundPageState extends State<RefundPage> {
  var _filter = _Filter.menunggu;
  Refund? _pilih;

  List<Refund> get _daftar => _filter == _Filter.menunggu
      ? adminStore.refundMenunggu
      : (adminStore.refund
            .where((r) => r.status != StatusAntrian.menunggu)
            .toList()
          ..sort((a, b) => b.diproses!.compareTo(a.diproses!)));

  Refund? get _aktif {
    final d = _daftar;
    if (_pilih != null && d.contains(_pilih)) return _pilih;
    return d.isEmpty ? null : d.first;
  }

  Future<void> _selesaikan(Refund r) async {
    final ref = await mintaReferensi(
      context,
      judul: 'Tandai refund ${r.booking.kode} selesai?',
      ringkasan:
          'Pastikan ${rupiah(r.nominal)} sudah ditransfer ke ${r.rekening.bank} ${r.rekening.nomor} a.n. ${r.rekening.atasNama}.',
      tombol: 'Refund selesai',
    );
    if (ref == null || !mounted) return;
    adminStore.selesaikanRefund(r, ref);
    setState(() => _pilih = null);
    kabari(context, 'Refund ${r.booking.kode} selesai. Penyewa diberi tahu.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: adminStore,
      builder: (context, _) {
        final daftar = _daftar;
        final aktif = _aktif;
        final totalMenunggu = adminStore.refundMenunggu.fold(
          0,
          (s, r) => s + r.nominal,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Pembatalan & refund',
                subtitle: adminStore.refundMenunggu.isEmpty
                    ? 'Tidak ada refund yang perlu ditransfer.'
                    : '${rupiah(totalMenunggu)} perlu dikembalikan ke ${adminStore.refundMenunggu.length} penyewa. Dana kembali penuh dikurangi biaya layanan.',
              ),
              Expanded(
                child: DaftarDetail(
                  daftar: Panel(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmenPil<_Filter>(
                          pilihan: [
                            (
                              _Filter.menunggu,
                              'Perlu ditransfer · ${adminStore.refundMenunggu.length}',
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
                                  icon: LucideIcons.circleCheck,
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
                            icon: LucideIcons.undo2,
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
      },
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
          Text(r.booking.kode, style: AdminText.mono),
          const Spacer(),
          if (r.status == StatusAntrian.menunggu)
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
    final menunggu = r.status == StatusAntrian.menunggu;
    return Panel(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(b.kode, style: AdminText.mono.copyWith(fontSize: 20)),
              Pill.booking(b.status),
              if (menunggu) SlaPill(tenggat: r.tenggat),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Diajukan ${tanggalJam(r.diajukan)} oleh ${r.namaPenyewa} · ${b.organisasi}',
            style: AdminText.caption,
          ),
          const SizedBox(height: 20),
          if (!menunggu)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: PitaHasil(
                ok: true,
                judul: 'Refund sudah ditransfer',
                pesan: 'Ref. ${r.referensi} · ${tanggalJam(r.diproses!)}',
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
                  LucideIcons.messageSquareQuote,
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
                  RincianRow(
                    'Biaya layanan (tidak dikembalikan)',
                    '−${rupiah(Booking.biayaLayanan)}',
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
              InfoItem('Acara', b.acara),
              InfoItem('Tempat', '${b.venue.nama} · ${b.room.nama}'),
              InfoItem('Jadwal', jadwalBooking(b)),
            ],
          ),
          if (menunggu) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: InkButton(
                label: 'Tandai sudah ditransfer',
                icon: LucideIcons.send,
                onPressed: onSelesai,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
