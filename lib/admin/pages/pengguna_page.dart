import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/rincian_penalti.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/validators.dart';
import '../../domain/account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Saring {
  semua('Semua'),
  penyewa('Penyewa'),
  mitra('Mitra'),
  disuspend('Disuspend'),
  bermasalah('Penyewa bermasalah'),
  mitraBermasalah('Mitra bermasalah');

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
            _Saring.bermasalah =>
              p.role == UserRole.renter && s.penyewaBermasalah(p.id),
            _Saring.mitraBermasalah =>
              p.role == UserRole.partner && s.mitraBermasalah(p.id),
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
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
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
                        peringatan: store.peringatanPenyewa(daftar[i].id),
                        onLihatPeringatan:
                            (daftar[i].role == UserRole.renter
                                    ? store.peringatanPenyewa(daftar[i].id)
                                    : store.penaltyCounts[daftar[i].id] ?? 0) >
                                0
                            ? () => showDialog<void>(
                                context: context,
                                builder: (_) => ChangeNotifierProvider.value(
                                  value: store,
                                  child: _DialogPeringatan(p: daftar[i]),
                                ),
                              )
                            : null,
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
    required this.peringatan,
    required this.onSuspend,
    required this.onAktifkan,
    this.onLihatPeringatan,
  });

  final Profile p;
  final int booking;
  final int penalti;
  final int peringatan;
  final VoidCallback onSuspend;
  final VoidCallback onAktifkan;
  final VoidCallback? onLihatPeringatan;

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
                else if (mitra
                    ? penalti >= AdminPolicy.penaltyWarning
                    : peringatan >= BookingPolicy.renterWarningLimit)
                  const Pill(
                    'Bermasalah',
                    fg: AdminColors.warning,
                    bg: AdminColors.warningSoft,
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
              '${!mitra && peringatan > 0 ? ' · $peringatan peringatan' : ''}'
              '${p.createdAt == null ? '' : ' · gabung ${tanggalPendek(p.createdAt!)}'}'
              '${p.isSuspended && p.suspendReason != null ? '\nAlasan: ${p.suspendReason}' : ''}',
              style: AdminText.caption,
            ),
          ),
          if (onLihatPeringatan != null)
            GhostButton(
              label: mitra ? 'Penalti ($penalti)' : 'Peringatan ($peringatan)',
              icon: LucideIcons300.triangleAlert,
              onPressed: onLihatPeringatan,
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

/// Riwayat peringatan satu penyewa: alasan, booking, dan status ganti rugi.
class _DialogPeringatan extends StatelessWidget {
  const _DialogPeringatan({required this.p});
  final Profile p;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    if (p.role == UserRole.partner) return _DialogPenalti(p: p, store: store);
    final daftar = [
      for (final w in store.renterWarnings)
        if (w.renterId == p.id) w,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    const batas = BookingPolicy.renterWarningLimit;
    return AlertDialog(
      title: Text('Peringatan ${p.name}', style: AdminText.panelTitle),
      content: SizedBox(
        width: 520,
        child: daftar.isEmpty
            ? Text(
                'Belum ada peringatan.',
                style: AdminText.body.copyWith(color: AdminColors.muted),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${daftar.kasus >= batas ? '${daftar.kasus} peringatan: ditandai bermasalah.' : '${daftar.kasus} dari $batas peringatan.'}'
                      '${daftar.length > daftar.kasus ? ' (${daftar.length} catatan; satu sengketa dihitung sekali)' : ''}',
                      style: AdminText.body.copyWith(color: AdminColors.muted),
                    ),
                    const SizedBox(height: 12),
                    for (final w in daftar)
                      _BarisPeringatan(w: w, store: store),
                  ],
                ),
              ),
      ),
      actions: [
        GhostButton(label: 'Tutup', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

class _BarisPeringatan extends StatelessWidget {
  const _BarisPeringatan({required this.w, required this.store});
  final RenterWarning w;
  final AdminStore store;

  @override
  Widget build(BuildContext context) {
    BookingView? b;
    for (final x in store.bookings) {
      if (x.booking.id == w.bookingId) b = x;
    }
    Dispute? d;
    for (final x in b?.disputes ?? const <Dispute>[]) {
      if (x.id == w.disputeId) d = x;
    }
    final status = d == null || !d.hasDamages
        ? null
        : d.damagesWaivedAt != null
        ? 'Ganti rugi ${rupiah(d.damagesAmount!)} dibebaskan'
        : d.damagesSettled
        ? 'Ganti rugi ${rupiah(d.damagesAmount!)} lunas'
        : 'Ganti rugi ${rupiah(d.damagesAmount!)}, terbayar ${rupiah(d.damagesPaid)}'
              '${d.damagesOverdueAt != null ? ' (lewat tenggat)' : ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(w.reason.label, style: AdminText.tableStrong),
          Text(
            '${tanggalJam(w.createdAt)} · '
            '${b == null ? 'booking tidak ditemukan' : '${b.booking.eventName} (${b.venue.name})'}',
            style: AdminText.caption,
          ),
          if (d != null)
            Text('Laporan: ${d.description}', style: AdminText.caption),
          if (status != null) Text(status, style: AdminText.caption),
        ],
      ),
    );
  }
}

/// Riwayat penalti satu mitra: kejadian, booking, dan konteksnya.
class _DialogPenalti extends StatelessWidget {
  const _DialogPenalti({required this.p, required this.store});
  final Profile p;
  final AdminStore store;

  BookingView? _booking(String id) {
    for (final b in store.bookings) {
      if (b.booking.id == id) return b;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final daftar = [
      for (final x in store.partnerPenalties)
        if (x.partnerId == p.id) x,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    const batas = AdminPolicy.penaltyWarning;
    return AlertDialog(
      title: Text('Penalti ${p.name}', style: AdminText.panelTitle),
      content: SizedBox(
        width: 560,
        child: daftar.isEmpty
            ? Text(
                'Belum ada penalti.',
                style: AdminText.body.copyWith(color: AdminColors.muted),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      daftar.length >= batas
                          ? '${daftar.length} penalti: ditandai bermasalah (tanpa suspend otomatis).'
                          : '${daftar.length} dari $batas penalti.',
                      style: AdminText.body.copyWith(color: AdminColors.muted),
                    ),
                    const SizedBox(height: 12),
                    for (final x in daftar) ...[
                      for (final (k, v) in rincianPenalti(
                        x,
                        _booking(x.bookingId),
                        admin: true,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 150,
                                child: Text(k, style: AdminText.caption),
                              ),
                              Expanded(child: Text(v, style: AdminText.body)),
                            ],
                          ),
                        ),
                      const Divider(height: 20),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        GhostButton(label: 'Tutup', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}
