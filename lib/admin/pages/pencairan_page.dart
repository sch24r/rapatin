import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/format.dart';
import '../../data/models.dart';
import '../admin_data.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Filter { menunggu, riwayat }

/// Pencairan dikelompokkan per mitra: satu transfer per rekening mitra.
class PencairanPage extends StatefulWidget {
  const PencairanPage({super.key});

  @override
  State<PencairanPage> createState() => _PencairanPageState();
}

class _PencairanPageState extends State<PencairanPage> {
  var _filter = _Filter.menunggu;

  /// Kode booking yang TIDAK ikut ditransfer (default: semua ikut).
  final _dikecualikan = <String>{};

  Future<void> _transfer(
    Venue venue,
    Rekening rek,
    List<Pencairan> daftar,
  ) async {
    final ikut = daftar
        .where((p) => !_dikecualikan.contains(p.booking.kode))
        .toList();
    final total = ikut.fold(0, (s, p) => s + p.nominal);
    final ref = await mintaReferensi(
      context,
      judul: 'Tandai pencairan ${venue.nama} selesai?',
      ringkasan:
          '${ikut.length} booking, total ${rupiah(total)} ke ${rek.bank} ${rek.nomor} a.n. ${rek.atasNama}.',
      tombol: 'Sudah ditransfer',
    );
    if (ref == null || !mounted) return;
    adminStore.cairkan(ikut, ref);
    kabari(context, 'Pencairan ${rupiah(total)} ke ${venue.nama} tercatat.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: adminStore,
      builder: (context, _) {
        final menunggu = adminStore.pencairanMenunggu;
        final total = menunggu.fold(0, (s, p) => s + p.nominal);
        final terlambat = menunggu
            .where((p) => p.tenggat.isBefore(DateTime.now()))
            .length;

        // Kelompokkan per tempat (mitra).
        final grup = <String, List<Pencairan>>{};
        for (final p in menunggu) {
          grup.putIfAbsent(p.booking.venue.id, () => []).add(p);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Pencairan mitra',
                subtitle:
                    'Dana bersih (kotor − fee ${rupiah(Booking.feeMitra)}) diteruskan paling lama 2×24 jam setelah booking final.',
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Ringkasan(
                    LucideIcons.wallet,
                    rupiah(total),
                    'Total perlu dicairkan',
                  ),
                  _Ringkasan(
                    LucideIcons.store,
                    '${grup.length}',
                    'Mitra menunggu',
                  ),
                  _Ringkasan(
                    LucideIcons.triangleAlert,
                    '$terlambat',
                    'Lewat tenggat',
                    bahaya: terlambat > 0,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: SegmenPil<_Filter>(
                  pilihan: [
                    (_Filter.menunggu, 'Menunggu · ${menunggu.length}'),
                    (_Filter.riwayat, 'Riwayat'),
                  ],
                  nilai: _filter,
                  onChanged: (f) => setState(() => _filter = f),
                ),
              ),
              const SizedBox(height: 12),
              if (_filter == _Filter.riwayat)
                const _Riwayat()
              else if (grup.isEmpty)
                const Panel(
                  child: KosongState(
                    icon: LucideIcons.circleCheck,
                    judul: 'Semua dana mitra sudah dicairkan',
                    pesan: 'Booking yang menjadi final akan muncul di sini.',
                  ),
                )
              else
                for (final daftar in grup.values) ...[
                  _GrupMitra(
                    daftar: daftar,
                    dikecualikan: _dikecualikan,
                    onToggle: (kode) => setState(() {
                      _dikecualikan.contains(kode)
                          ? _dikecualikan.remove(kode)
                          : _dikecualikan.add(kode);
                    }),
                    onTransfer: () => _transfer(
                      daftar.first.booking.venue,
                      daftar.first.rekening,
                      daftar,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _Ringkasan extends StatelessWidget {
  const _Ringkasan(this.icon, this.nilai, this.label, {this.bahaya = false});
  final IconData icon;
  final String nilai;
  final String label;
  final bool bahaya;

  @override
  Widget build(BuildContext context) => Container(
    width: 240,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AdminColors.panel,
      borderRadius: AdminRadii.panelAll,
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: bahaya ? AdminColors.dangerSoft : AdminColors.subtle,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: bahaya ? AdminColors.danger : AdminColors.text,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nilai, style: AdminText.panelTitle),
              Text(label, style: AdminText.caption),
            ],
          ),
        ),
      ],
    ),
  );
}

class _GrupMitra extends StatelessWidget {
  const _GrupMitra({
    required this.daftar,
    required this.dikecualikan,
    required this.onToggle,
    required this.onTransfer,
  });

  final List<Pencairan> daftar;
  final Set<String> dikecualikan;
  final ValueChanged<String> onToggle;
  final VoidCallback onTransfer;

  static const _kolom = [
    Kolom('Kode', flex: 2),
    Kolom('Acara', flex: 4),
    Kolom('Booking final', flex: 3),
    Kolom('Tenggat', flex: 2),
    Kolom('Kotor', flex: 2, kanan: true),
    Kolom('Bersih', flex: 2, kanan: true),
  ];

  @override
  Widget build(BuildContext context) {
    final venue = daftar.first.booking.venue;
    final rek = daftar.first.rekening;
    final ikut = daftar
        .where((p) => !dikecualikan.contains(p.booking.kode))
        .toList();
    final total = ikut.fold(0, (s, p) => s + p.nominal);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Inisial(venue.nama, size: 40, dark: true),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(venue.nama, style: AdminText.panelTitle),
                      Text(
                        '${daftar.length} booking final · ${venue.area}',
                        style: AdminText.caption,
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(
                width: 340,
                child: RekeningCard(
                  bank: rek.bank,
                  nomor: rek.nomor,
                  atasNama: rek.atasNama,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TabelGeser(
            child: Column(
              children: [
                const TabelHeader(kolom: _kolom, leading: SizedBox(width: 32)),
                for (final p in daftar)
                  TabelBaris(
                    kolom: _kolom,
                    onTap: () => onToggle(p.booking.kode),
                    leading: SizedBox(
                      width: 32,
                      child: Checkbox(
                        value: !dikecualikan.contains(p.booking.kode),
                        onChanged: (_) => onToggle(p.booking.kode),
                        semanticLabel: 'Ikutkan ${p.booking.kode}',
                      ),
                    ),
                    sel: [
                      Text(p.booking.kode, style: AdminText.mono),
                      SelDuaBaris(p.booking.acara, p.booking.organisasi),
                      Text(tanggalJam(p.finalSejak), style: AdminText.table),
                      SlaPill(tenggat: p.tenggat),
                      Text(rupiah(p.booking.kotor), style: AdminText.table),
                      Text(rupiah(p.nominal), style: AdminText.tableStrong),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${ikut.length} dipilih · ',
                      style: AdminText.caption,
                    ),
                    TextSpan(text: rupiah(total), style: AdminText.panelTitle),
                  ],
                ),
              ),
              InkButton(
                label: 'Tandai sudah ditransfer',
                icon: LucideIcons.send,
                onPressed: ikut.isEmpty ? null : onTransfer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Riwayat extends StatelessWidget {
  const _Riwayat();

  static const _kolom = [
    Kolom('Kode', flex: 2),
    Kolom('Mitra', flex: 3),
    Kolom('Rekening', flex: 3),
    Kolom('Ditransfer', flex: 3),
    Kolom('No. referensi', flex: 3),
    Kolom('Nominal', flex: 2, kanan: true),
  ];

  @override
  Widget build(BuildContext context) {
    final daftar =
        adminStore.pencairan
            .where((p) => p.status == StatusAntrian.selesai)
            .toList()
          ..sort((a, b) => b.diproses!.compareTo(a.diproses!));
    return Panel(
      child: daftar.isEmpty
          ? const KosongState(
              icon: LucideIcons.history,
              judul: 'Belum ada riwayat pencairan',
              pesan: 'Pencairan yang ditandai selesai tercatat di sini.',
            )
          : TabelGeser(
              child: Column(
                children: [
                  const TabelHeader(kolom: _kolom),
                  for (final p in daftar)
                    TabelBaris(
                      kolom: _kolom,
                      sel: [
                        Text(p.booking.kode, style: AdminText.mono),
                        Text(
                          p.booking.venue.nama,
                          style: AdminText.tableStrong,
                        ),
                        Text(p.rekening.ringkas, style: AdminText.table),
                        Text(tanggalJam(p.diproses!), style: AdminText.table),
                        Text(p.referensi!, style: AdminText.mono),
                        Text(rupiah(p.nominal), style: AdminText.tableStrong),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}
