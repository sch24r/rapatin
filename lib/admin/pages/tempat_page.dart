import 'package:material_ui/material_ui.dart';

import '../../core/validators.dart';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/photo_store.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

enum _Filter { menunggu, diproses }

/// Verifikasi tempat baru dari mitra. Tempat baru tampil di aplikasi penyewa
/// hanya setelah disetujui (`tempat.status_verifikasi = terverifikasi`).
/// Tenggat 1×24 jam sejak didaftarkan.
class TempatPage extends StatefulWidget {
  const TempatPage({super.key});

  @override
  State<TempatPage> createState() => _TempatPageState();
}

class _TempatPageState extends State<TempatPage> {
  var _filter = _Filter.menunggu;
  PengajuanTempat? _pilih;

  List<PengajuanTempat> _daftar(AdminStore s) => _filter == _Filter.menunggu
      ? s.tempatMenunggu
      : (s.tempat.where((t) => t.status != VerificationStatus.pending).toList()
          ..sort(
            (a, b) =>
                (b.diverifikasiAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                    .compareTo(
                      a.diverifikasiAt ??
                          DateTime.fromMillisecondsSinceEpoch(0),
                    ),
          ));

  PengajuanTempat? _aktif(List<PengajuanTempat> d) {
    if (_pilih != null && d.contains(_pilih)) return _pilih;
    return d.isEmpty ? null : d.first;
  }

  Future<void> _setujui(PengajuanTempat t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Setujui ${t.nama}?', style: AdminText.panelTitle),
        content: SizedBox(
          width: 420,
          child: Text(
            'Tempat dan ${t.ruang.length} ruangnya langsung tampil di aplikasi '
            'penyewa, dan ${t.pengelola.nama} diberi tahu.',
            style: AdminText.body,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        actions: [
          GhostButton(label: 'Batal', onPressed: () => Navigator.pop(ctx)),
          InkButton(
            label: 'Setujui tempat',
            icon: LucideIcons300.check,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final store = context.read<AdminStore>();
    final berhasil = await jalankanAksi(
      context,
      () => store.verifikasiTempat(t, setuju: true),
      sukses: '${t.nama} terverifikasi. Mitra diberi tahu.',
    );
    if (berhasil && mounted) setState(() => _pilih = null);
  }

  Future<void> _tolak(PengajuanTempat t) async {
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => _DialogTolak(t: t),
    );
    if (alasan == null || !mounted) return;
    final store = context.read<AdminStore>();
    final berhasil = await jalankanAksi(
      context,
      () => store.verifikasiTempat(t, setuju: false, catatan: alasan),
      sukses: '${t.nama} ditolak. Alasan dikirim ke mitra.',
    );
    if (berhasil && mounted) setState(() => _pilih = null);
  }

  Future<void> _bukaKembali(PengajuanTempat t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Buka kembali ${t.nama}?', style: AdminText.panelTitle),
        content: Text(
          'Tempat tampil lagi di aplikasi penyewa dan bisa menerima booking baru.',
          style: AdminText.body,
        ),
        actions: [
          GhostButton(label: 'Batal', onPressed: () => Navigator.pop(ctx)),
          InkButton(
            label: 'Buka kembali',
            icon: LucideIcons300.rotateCcw,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final store = context.read<AdminStore>();
    await jalankanAksi(
      context,
      () => store.bukaKembaliTempat(t),
      sukses: '${t.nama} dibuka kembali.',
    );
  }

  Future<void> _suspend(PengajuanTempat t) async {
    final alasan = await showDialog<String>(
      context: context,
      builder: (_) => _DialogSuspend(t: t),
    );
    if (alasan == null || !mounted) return;
    final store = context.read<AdminStore>();
    final berhasil = await jalankanAksi(
      context,
      () => store.suspendTempat(t, alasan),
      sukses: '${t.nama} disuspend. Riwayat booking tetap tersimpan.',
    );
    if (berhasil && mounted) setState(() => _pilih = null);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final daftar = _daftar(store);
    final aktif = _aktif(daftar);
    final jumlahMenunggu = store.tempatMenunggu.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'Verifikasi tempat',
            subtitle: 'Tempat baru dari mitra tampil di aplikasi penyewa setelah disetujui. Tenggat 1×24 jam.',
          ),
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
                                  ? 'Semua tempat sudah diverifikasi'
                                  : 'Belum ada yang diproses',
                              pesan: _filter == _Filter.menunggu
                                  ? 'Pendaftaran tempat baru dari mitra muncul di sini.'
                                  : 'Tempat yang disetujui atau ditolak tercatat di sini.',
                            )
                          : ListView(
                              children: [
                                for (final t in daftar)
                                  KartuAntrian(
                                    terpilih: t == aktif,
                                    onTap: () => setState(() => _pilih = t),
                                    child: _ItemDaftar(t: t),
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
                        icon: LucideIcons300.store,
                        judul: 'Pilih pengajuan tempat',
                        pesan: 'Foto, data pengelola, dan daftar ruang muncul di sini.',
                      ),
                    )
                  : _Detail(
                      key: ObjectKey(aktif),
                      t: aktif,
                      onSetujui: () => _setujui(aktif),
                      onTolak: () => _tolak(aktif),
                      onSuspend: () => _suspend(aktif),
                      onBukaKembali: () => _bukaKembali(aktif),
                    ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

Widget _pilStatus(PengajuanTempat t) => switch (t.status) {
  VerificationStatus.pending => SlaPill(tenggat: t.tenggat),
  VerificationStatus.verified when t.disuspend => const Pill(
    'Disuspend',
    fg: AdminColors.danger,
    bg: AdminColors.dangerSoft,
  ),
  VerificationStatus.verified => const Pill(
    'Terverifikasi',
    fg: AdminColors.success,
    bg: AdminColors.successSoft,
  ),
  VerificationStatus.rejected => const Pill(
    'Ditolak',
    fg: AdminColors.danger,
    bg: AdminColors.dangerSoft,
  ),
};

String _jam(int j) => jamDariMenit(j * 60);

class _ItemDaftar extends StatelessWidget {
  const _ItemDaftar({required this.t});
  final PengajuanTempat t;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              t.nama,
              style: AdminText.tableStrong,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          _pilStatus(t),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        '${t.pengelola.nama} · ${t.area}',
        style: AdminText.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      Text(
        '${t.ruang.length} ruang · didaftarkan ${waktuLalu(t.dibuat)}',
        style: AdminText.caption,
      ),
    ],
  );
}

// ───────────────────────── Detail ─────────────────────────

class _Detail extends StatelessWidget {
  const _Detail({
    super.key,
    required this.t,
    required this.onSetujui,
    required this.onTolak,
    required this.onSuspend,
    required this.onBukaKembali,
  });

  final PengajuanTempat t;
  final VoidCallback onSetujui;
  final VoidCallback onTolak;
  final VoidCallback onSuspend;
  final VoidCallback onBukaKembali;

  static const _kolomRuang = [
    Kolom('Ruang', flex: 4),
    Kolom('Kapasitas', flex: 2),
    Kolom('Sewa / jam', flex: 2, kanan: true),
    Kolom('Min. order / orang', flex: 3, kanan: true),
    Kolom('Batas durasi', flex: 2, kanan: true),
  ];

  @override
  Widget build(BuildContext context) {
    final menunggu = t.status == VerificationStatus.pending;
    final p = t.pengelola;
    return PanelDetail(
      kepala: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(t.nama, style: AdminText.pageTitle.copyWith(fontSize: 20)),
              _pilStatus(t),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Didaftarkan ${tanggalJam(t.dibuat)} oleh ${p.nama} · ${t.area}',
            style: AdminText.caption,
          ),
        ],
      ),
      isi: [
        const SizedBox(height: 20),
        if (t.status == VerificationStatus.verified)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PitaHasil(
              ok: true,
              judul: 'Tempat terverifikasi',
              pesan:
                  'Disetujui ${t.diverifikasiAt == null ? '-' : tanggalJam(t.diverifikasiAt!)}. Sudah tampil di aplikasi penyewa.',
            ),
          ),
        if (t.status == VerificationStatus.rejected)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PitaHasil(
              ok: false,
              judul: 'Tempat ditolak',
              pesan:
                  '${t.catatan} · ${t.diverifikasiAt == null ? '-' : tanggalJam(t.diverifikasiAt!)}',
            ),
          ),
        _Galeri(foto: t.foto, nama: t.nama),
        const SizedBox(height: 20),
        Wrap(
          spacing: 32,
          runSpacing: 14,
          children: [
            InfoItem('Alamat', t.alamat),
            InfoItem('Kontak WA', t.kontakWa),
            InfoItem(
              'Jam operasional',
              '${_jam(t.jamBuka)}–${_jam(t.jamTutup)}',
            ),
            InfoItem('Fasilitas', t.fasilitas.map((f) => f.label).join(', ')),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AdminColors.subtle,
            borderRadius: AdminRadii.tileAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Deskripsi dari mitra', style: AdminText.caption),
              const SizedBox(height: 2),
              Text(t.deskripsi, style: AdminText.body),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Text('Pengelola', style: AdminText.panelTitle),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final data = Wrap(
              spacing: 32,
              runSpacing: 14,
              children: [
                InfoItem('Nama', p.nama),
                InfoItem('Email', p.email),
                InfoItem('No. HP', p.hp),
              ],
            );
            final rek = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Rekening pencairan', style: AdminText.caption),
                const SizedBox(height: 6),
                RekeningCard(
                  bank: p.rekening.bank,
                  nomor: p.rekening.nomor,
                  atasNama: p.rekening.atasNama,
                ),
              ],
            );
            if (c.maxWidth < 640) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [data, const SizedBox(height: 16), rek],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: data),
                const SizedBox(width: 24),
                SizedBox(width: 320, child: rek),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Text('Ruang (${t.ruang.length})', style: AdminText.panelTitle),
        const SizedBox(height: 12),
        TabelGeser(
          minimum: 640,
          child: Column(
            children: [
              const TabelHeader(kolom: _kolomRuang),
              for (final r in t.ruang)
                TabelBaris(
                  kolom: _kolomRuang,
                  sel: [
                    Text(r.nama, style: AdminText.tableStrong),
                    Text(
                      '${r.kapasitasMin}–${r.kapasitasMaks} orang',
                      style: AdminText.table,
                    ),
                    Text(
                      r.sewaPerJam == 0 ? 'Gratis' : rupiah(r.sewaPerJam),
                      style: AdminText.table,
                    ),
                    Text(rupiah(r.minOrderPerOrang), style: AdminText.table),
                    Text(
                      'maks. ${r.batasDurasiJam} jam',
                      style: AdminText.table,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
      aksi: t.disuspend
          ? BarAksi(
              keterangan: t.venue.archiveReason == null
                  ? 'Tempat ditutup dan tidak tampil di aplikasi penyewa.'
                  : 'Alasan: ${t.venue.archiveReason}',
              tombol: [
                InkButton(
                  label: 'Buka kembali',
                  icon: LucideIcons300.rotateCcw,
                  onPressed: onBukaKembali,
                ),
              ],
            )
          : t.status == VerificationStatus.verified
          ? BarAksi(
              keterangan: 'Tempat hilang dari pencarian penyewa. Riwayat booking dan uang tetap.',
              tombol: [
                GhostButton(
                  label: 'Suspend tempat',
                  icon: LucideIcons300.ban,
                  danger: true,
                  onPressed: onSuspend,
                ),
              ],
            )
          : !menunggu
          ? null
          : BarAksi(
              keterangan:
                  'Setelah disetujui, ${t.ruang.length} ruang langsung tampil '
                  'di aplikasi penyewa.',
              tombol: [
                GhostButton(
                  label: 'Tolak',
                  icon: LucideIcons300.x,
                  danger: true,
                  onPressed: onTolak,
                ),
                InkButton(
                  label: 'Setujui tempat',
                  icon: LucideIcons300.check,
                  onPressed: onSetujui,
                ),
              ],
            ),
    );
  }
}

/// Foto tempat. Nanti URL dari Storage (`tempat.foto`); sekarang aset contoh.
class _Galeri extends StatelessWidget {
  const _Galeri({required this.foto, required this.nama});
  final List<String> foto;
  final String nama;

  void _buka(BuildContext context, int i) => showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960, maxHeight: 640),
            child: InteractiveViewer(
              maxScale: 4,
              child: _Foto(foto[i], fit: BoxFit.contain),
            ),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: IconButton.filled(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(ctx),
              style: IconButton.styleFrom(
                backgroundColor: AdminColors.ink,
                foregroundColor: AdminColors.onInk,
              ),
              icon: const Icon(LucideIcons300.x, size: 18),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (foto.isEmpty) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AdminColors.subtle,
          borderRadius: AdminRadii.tileAll,
        ),
        alignment: Alignment.center,
        child: Text('Mitra belum mengunggah foto', style: AdminText.caption),
      );
    }
    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: foto.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) => Semantics(
          button: true,
          label: 'Foto ${i + 1} $nama, buka ukuran penuh',
          child: Material(
            borderRadius: AdminRadii.tileAll,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _buka(context, i),
              child: SizedBox(width: i == 0 ? 280 : 180, child: _Foto(foto[i])),
            ),
          ),
        ),
      ),
    );
  }
}

class _Foto extends StatelessWidget {
  const _Foto(this.path, {this.fit = BoxFit.cover});
  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image(
    image: photoProvider(path),
    fit: fit,
    errorBuilder: (_, _, _) => Container(
      color: AdminColors.subtle,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons300.imageOff, color: AdminColors.muted),
          const SizedBox(height: 6),
          Text('Foto gagal dimuat', style: AdminText.caption),
        ],
      ),
    ),
  );
}

// ───────────────────────── Dialog tolak ─────────────────────────

class _DialogSuspend extends StatefulWidget {
  const _DialogSuspend({required this.t});
  final PengajuanTempat t;

  @override
  State<_DialogSuspend> createState() => _DialogSuspendState();
}

class _DialogSuspendState extends State<_DialogSuspend> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Suspend ${widget.t.nama}?', style: AdminText.panelTitle),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tempat tidak tampil dan tidak menerima booking baru. Ditolak otomatis bila masih ada booking berjalan: batalkan atau selesaikan dulu. Alasan dicatat di log.',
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
          icon: LucideIcons300.ban,
          onPressed: Validators.reasonOk(_ctrl.text)
              ? () => Navigator.pop(context, _ctrl.text.trim())
              : null,
        ),
      ],
    );
  }
}

class _DialogTolak extends StatefulWidget {
  const _DialogTolak({required this.t});
  final PengajuanTempat t;

  @override
  State<_DialogTolak> createState() => _DialogTolakState();
}

class _DialogTolakState extends State<_DialogTolak> {
  static const _contoh = [
    'Foto tidak sesuai atau kurang jelas',
    'Kapasitas ruang tidak masuk akal',
    'Alamat tidak bisa ditemukan',
    'Data rekening tidak sesuai nama pengelola',
  ];

  final _ctrl = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _kirim() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _ctrl.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Tolak ${widget.t.nama}?', style: AdminText.panelTitle),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alasan dikirim ke mitra supaya bisa memperbaiki data lalu mengajukan ulang.',
                style: AdminText.body.copyWith(color: AdminColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in _contoh)
                    ActionChip(
                      label: Text(c, style: AdminText.label),
                      onPressed: () {
                        _ctrl.text = c;
                        // Hapus pesan error kalau tadi sempat muncul.
                        _form.currentState?.validate();
                      },
                      backgroundColor: AdminColors.subtle,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: AdminRadii.pillAll,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Alasan penolakan', style: AdminText.label),
              const SizedBox(height: 6),
              TextFormField(
                controller: _ctrl,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Jelaskan apa yang perlu diperbaiki mitra',
                ),
                validator: (v) => !Validators.reasonOk(v ?? '')
                    ? 'Alasan wajib diisi (minimal 10 karakter)'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        GhostButton(label: 'Batal', onPressed: () => Navigator.pop(context)),
        InkButton(label: 'Tolak tempat', danger: true, onPressed: _kirim),
      ],
    );
  }
}
