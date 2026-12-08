import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/validators.dart';
import '../../domain/account.dart';
import '../../domain/enums.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Saring {
  semua('Semua'),
  penyewa('Penyewa'),
  mitra('Mitra'),
  disuspend('Disuspend');

  const _Saring(this.label);
  final String label;
}

/// Manajemen pengguna: lihat penyewa & mitra, suspend / aktifkan kembali.
/// Suspend memblokir login; riwayat booking dan uang tetap utuh.
class PenggunaPage extends StatefulWidget {
  const PenggunaPage({super.key});

  @override
  State<PenggunaPage> createState() => _PenggunaPageState();
}

class _PenggunaPageState extends State<PenggunaPage> {
  _Saring _saring = _Saring.semua;
  final _cari = TextEditingController();

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  List<Profile> _daftar(AdminStore s) {
    final q = _cari.text.trim().toLowerCase();
    return [
      for (final p in s.pengguna)
        if (!p.isDeleted || _saring == _Saring.semua)
          if (switch (_saring) {
            _Saring.semua => true,
            _Saring.penyewa => p.role == UserRole.renter,
            _Saring.mitra => p.role == UserRole.partner,
            _Saring.disuspend => p.isSuspended,
          })
            if (q.isEmpty ||
                p.name.toLowerCase().contains(q) ||
                p.email.toLowerCase().contains(q))
              p,
    ]..sort(
      (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );
  }

  Future<void> _suspend(Profile p) async {
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => _DialogSuspendPengguna(p: p),
    );
    if (alasan == null || !mounted) return;
    final store = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => store.suspendPengguna(p, alasan),
      sukses: '${p.name} disuspend. Riwayatnya tetap tersimpan.',
    );
  }

  Future<void> _aktifkan(Profile p) async {
    final store = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => store.aktifkanPengguna(p),
      sukses: '${p.name} diaktifkan kembali.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final daftar = _daftar(store);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'Pengguna',
            subtitle: 'Penyewa dan mitra. Suspend memblokir login tanpa menghapus riwayat booking atau uang.',
          ),
          Row(
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  controller: _cari,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama atau email',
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
                      icon: LucideIcons300.users,
                      judul: 'Tidak ada pengguna',
                      pesan: 'Ubah kata kunci atau filter.',
                    )
                  : ListView.separated(
                      itemCount: daftar.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) => _Baris(
                        p: daftar[i],
                        booking: store.jumlahBooking(daftar[i]),
                        penalti: store.penaltyCounts[daftar[i].id] ?? 0,
                        onSuspend: () => _suspend(daftar[i]),
                        onAktifkan: () => _aktifkan(daftar[i]),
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
    required this.p,
    required this.booking,
    required this.penalti,
    required this.onSuspend,
    required this.onAktifkan,
  });

  final Profile p;
  final int booking;
  final int penalti;
  final VoidCallback onSuspend;
  final VoidCallback onAktifkan;

  @override
  Widget build(BuildContext context) {
    final mitra = p.role == UserRole.partner;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: AdminText.tableStrong),
                Text(p.email, style: AdminText.caption),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Wrap(
              spacing: 6,
              children: [
                Pill(
                  mitra ? 'Mitra' : 'Penyewa',
                  fg: AdminColors.ink,
                  bg: AdminColors.subtle,
                ),
                if (p.isDeleted)
                  const Pill(
                    'Dihapus',
                    fg: AdminColors.muted,
                    bg: AdminColors.subtle,
                  )
                else if (p.isSuspended)
                  const Pill(
                    'Disuspend',
                    fg: AdminColors.danger,
                    bg: AdminColors.dangerSoft,
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '$booking booking'
              '${mitra && penalti > 0 ? ' · $penalti penalti' : ''}'
              '${p.createdAt == null ? '' : ' · gabung ${tanggalPendek(p.createdAt!)}'}'
              '${p.isSuspended && p.suspendReason != null ? '\nAlasan: ${p.suspendReason}' : ''}',
              style: AdminText.caption,
            ),
          ),
          SizedBox(
            width: 150,
            child: Align(
              alignment: Alignment.centerRight,
              child: p.isDeleted
                  ? const SizedBox.shrink()
                  : p.isSuspended
                  ? GhostButton(
                      label: 'Aktifkan',
                      icon: LucideIcons300.userCheck,
                      onPressed: onAktifkan,
                    )
                  : GhostButton(
                      label: 'Suspend',
                      icon: LucideIcons300.userX,
                      danger: true,
                      onPressed: onSuspend,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogSuspendPengguna extends StatefulWidget {
  const _DialogSuspendPengguna({required this.p});
  final Profile p;

  @override
  State<_DialogSuspendPengguna> createState() => _DialogSuspendPenggunaState();
}

class _DialogSuspendPenggunaState extends State<_DialogSuspendPengguna> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Suspend ${widget.p.name}?', style: AdminText.panelTitle),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengguna tidak bisa masuk sampai diaktifkan lagi. Booking yang sudah berjalan tidak dibatalkan otomatis. Alasan dicatat di log.',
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
          label: 'Suspend',
          icon: LucideIcons300.userX,
          onPressed: Validators.reasonOk(_ctrl.text)
              ? () => Navigator.pop(context, _ctrl.text.trim())
              : null,
        ),
      ],
    );
  }
}
