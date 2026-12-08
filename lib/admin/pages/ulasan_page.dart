import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/validators.dart';
import '../../domain/booking.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Saring {
  semua('Semua'),
  disembunyikan('Disembunyikan');

  const _Saring(this.label);
  final String label;
}

/// Moderasi ulasan: admin melihat nama asli penulis, bisa menyembunyikan
/// ulasan yang melanggar (mis. setelah dilaporkan mitra lewat Chat bantuan)
/// dan menampilkannya kembali. Data ulasan tidak pernah dihapus.
class UlasanPage extends StatefulWidget {
  const UlasanPage({super.key});

  @override
  State<UlasanPage> createState() => _UlasanPageState();
}

class _UlasanPageState extends State<UlasanPage> {
  _Saring _saring = _Saring.semua;
  final _cari = TextEditingController();

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _sembunyikan(BookingView v) async {
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogSembunyikan(),
    );
    if (alasan == null || !mounted) return;
    final store = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => store.sembunyikanUlasan(v, alasan),
      sukses: 'Ulasan disembunyikan dari publik.',
    );
  }

  Future<void> _tampilkan(BookingView v) async {
    final store = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => store.tampilkanUlasan(v),
      sukses: 'Ulasan ditampilkan kembali.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final q = _cari.text.trim().toLowerCase();
    final daftar = [
      for (final v in store.ulasan)
        if (_saring == _Saring.semua || v.rating!.hiddenAt != null)
          if (q.isEmpty ||
              v.venue.name.toLowerCase().contains(q) ||
              v.renterName.toLowerCase().contains(q) ||
              (v.rating!.comment ?? '').toLowerCase().contains(q))
            v,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'Ulasan',
            subtitle: 'Ulasan penyewa yang tampil publik. Sembunyikan yang melanggar; rata-rata tempat ikut disesuaikan dan tindakan dicatat di log.',
          ),
          Row(
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  controller: _cari,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Cari tempat, penulis, atau isi ulasan',
                    prefixIcon: Icon(LucideIcons300.search, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final f in _Saring.values)
                    ChoiceChip(
                      label: Text(f.label),
                      selected: _saring == f,
                      onSelected: (_) => setState(() => _saring = f),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Panel(
              child: daftar.isEmpty
                  ? const KosongState(
                      icon: LucideIcons300.star,
                      judul: 'Belum ada ulasan',
                      pesan: 'Ubah kata kunci atau filter.',
                    )
                  : ListView.separated(
                      itemCount: daftar.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) => _Baris(
                        v: daftar[i],
                        onSembunyikan: () => _sembunyikan(daftar[i]),
                        onTampilkan: () => _tampilkan(daftar[i]),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.v,
    required this.onSembunyikan,
    required this.onTampilkan,
  });

  final BookingView v;
  final VoidCallback onSembunyikan;
  final VoidCallback onTampilkan;

  @override
  Widget build(BuildContext context) {
    final r = v.rating!;
    final tersembunyi = r.hiddenAt != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.venue.name, style: AdminText.tableStrong),
                Text(
                  '${v.renterName}${r.anonymous ? ' (tampil anonim)' : ''} · ${v.code}',
                  style: AdminText.caption,
                ),
                Text(tanggalPendek(r.createdAt), style: AdminText.caption),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${'★' * r.value}${'☆' * (5 - r.value)}',
                  style: AdminText.tableStrong,
                ),
                Text(r.comment ?? '(tanpa teks)', style: AdminText.body),
                if (r.reply != null)
                  Text('Balasan mitra: ${r.reply}', style: AdminText.caption),
                if (tersembunyi)
                  Text(
                    'Disembunyikan: ${r.hiddenReason ?? '-'}',
                    style: AdminText.caption.copyWith(
                      color: AdminColors.danger,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 170,
            child: Align(
              alignment: Alignment.centerRight,
              child: tersembunyi
                  ? GhostButton(
                      label: 'Tampilkan',
                      icon: LucideIcons300.eye,
                      onPressed: onTampilkan,
                    )
                  : GhostButton(
                      label: 'Sembunyikan',
                      icon: LucideIcons300.eyeOff,
                      danger: true,
                      onPressed: onSembunyikan,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogSembunyikan extends StatefulWidget {
  const _DialogSembunyikan();

  @override
  State<_DialogSembunyikan> createState() => _DialogSembunyikanState();
}

class _DialogSembunyikanState extends State<_DialogSembunyikan> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Sembunyikan ulasan?', style: AdminText.panelTitle),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ulasan hilang dari halaman tempat dan tidak dihitung di rata-rata. Penulis tetap melihatnya di bookingnya. Alasan dicatat di log.',
              style: AdminText.body.copyWith(color: AdminColors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: Validators.reasonHint),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        GhostButton(label: 'Batal', onPressed: () => Navigator.pop(context)),
        InkButton(
          label: 'Sembunyikan',
          icon: LucideIcons300.eyeOff,
          onPressed: Validators.reasonOk(_ctrl.text)
              ? () => Navigator.pop(context, _ctrl.text.trim())
              : null,
        ),
      ],
    );
  }
}
