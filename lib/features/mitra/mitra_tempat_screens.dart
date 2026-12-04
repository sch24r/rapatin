import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';

/// M10 · Kelola tempat.
class KelolaTempatTab extends StatefulWidget {
  const KelolaTempatTab({super.key});

  @override
  State<KelolaTempatTab> createState() => _KelolaTempatTabState();
}

final _menuMitra = ValueNotifier<List<MenuPaket>>(kingKong.menu);

/// Baca foto tempat dari galeri/kamera (maks. 5 MB, divalidasi sebagai
/// gambar). Null bila batal atau gagal; pesan galat sudah ditampilkan.
Future<Uint8List?> bacaFotoTempat(
  BuildContext context,
  ImageSource sumber,
) async {
  try {
    final file = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null || !context.mounted) return null;
    if (await file.length() > 5 * 1024 * 1024) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih foto berukuran maksimal 5 MB.')),
        );
      }
      return null;
    }
    final data = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(data, targetWidth: 80);
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
    return data;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Foto gagal dibuka. Periksa izin kamera atau pilih gambar lain.',
          ),
        ),
      );
    }
    return null;
  }
}

/// Foto tempat milik mitra (dipakai layar Foto tempat dan onboarding).
final fotoTempat = ValueNotifier<List<ImageProvider>>(
  {
    AssetImage(kingKong.foto),
    for (final ruang in kingKong.rooms) ruang.foto,
  }.toList(growable: false),
);

class MitraFotoTempatScreen extends StatefulWidget {
  const MitraFotoTempatScreen({super.key});

  @override
  State<MitraFotoTempatScreen> createState() => _MitraFotoTempatScreenState();
}

class _MitraFotoTempatScreenState extends State<MitraFotoTempatScreen> {
  bool _memilih = false;

  Future<void> _tambahFoto() async {
    setState(() => _memilih = true);
    try {
      final data = await bacaFotoTempat(context, ImageSource.gallery);
      if (mounted && data != null) {
        fotoTempat.value = [MemoryImage(data), ...fotoTempat.value];
      }
    } finally {
      if (mounted) setState(() => _memilih = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Foto tempat'),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          onPressed: _memilih ? null : _tambahFoto,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Tambah foto'),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<List<ImageProvider>>(
          valueListenable: fotoTempat,
          builder: (_, daftar, _) => GridView.extent(
            maxCrossAxisExtent: 240,
            padding: const EdgeInsets.all(Gap.x16),
            mainAxisSpacing: Gap.x12,
            crossAxisSpacing: Gap.x12,
            children: [
              for (final foto in daftar)
                AppCard(
                  padding: EdgeInsets.zero,
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => Dialog(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: InteractiveViewer(
                              child: Image(image: foto, fit: BoxFit.contain),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: Image(
                    image: foto,
                    fit: BoxFit.cover,
                    semanticLabel:
                        'Foto ${kingKong.nama} ${daftar.indexOf(foto) + 1}',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MitraMenuPaketScreen extends StatelessWidget {
  const MitraMenuPaketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Menu & paket'),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Tambah menu/paket'),
          onPressed: () async {
            final paket = await Navigator.push<MenuPaket>(
              context,
              MaterialPageRoute(builder: (_) => const _TambahMenuScreen()),
            );
            if (paket != null) {
              _menuMitra.value = [paket, ..._menuMitra.value];
            }
          },
        ),
      ),
      body: ValueListenableBuilder<List<MenuPaket>>(
        valueListenable: _menuMitra,
        builder: (_, menu, _) => menu.isEmpty
            ? const Center(child: Text('Belum ada menu atau paket.'))
            : ListView.separated(
                padding: const EdgeInsets.all(Gap.x16),
                itemCount: menu.length,
                separatorBuilder: (_, _) => const SizedBox(height: Gap.x12),
                itemBuilder: (_, index) => MenuCard(menu: menu[index]),
              ),
      ),
    );
  }
}

class _TambahMenuScreen extends StatefulWidget {
  const _TambahMenuScreen();

  @override
  State<_TambahMenuScreen> createState() => _TambahMenuScreenState();
}

class _TambahMenuScreenState extends State<_TambahMenuScreen> {
  final _form = GlobalKey<FormState>();
  String _nama = '', _deskripsi = '';
  int _harga = 0;
  Uint8List? _foto;
  bool _memilihFoto = false;

  Future<void> _pilihFoto(ImageSource sumber) async {
    setState(() => _memilihFoto = true);
    try {
      final data = await bacaFotoTempat(context, sumber);
      if (mounted && data != null) setState(() => _foto = data);
    } finally {
      if (mounted) setState(() => _memilihFoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Tambah menu/paket'),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(Gap.x16),
            children: [
              Text('Foto menu/paket (opsional)', style: AppText.h3),
              const SizedBox(height: Gap.x8),
              if (_foto case final bytes?)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    bytes,
                    height: 160,
                    fit: BoxFit.cover,
                    semanticLabel: 'Pratinjau foto menu',
                  ),
                ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _memilihFoto
                        ? null
                        : () => _pilihFoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Galeri'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _memilihFoto
                        ? null
                        : () => _pilihFoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Kamera'),
                  ),
                  if (_foto != null)
                    TextButton(
                      onPressed: _memilihFoto
                          ? null
                          : () => setState(() => _foto = null),
                      child: const Text('Hapus foto'),
                    ),
                ],
              ),
              if (_memilihFoto) const LinearProgressIndicator(),
              const SizedBox(height: Gap.x16),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Nama menu/paket'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Isi nama menu atau paket.'
                    : null,
                onSaved: (v) => _nama = v!.trim(),
              ),
              const SizedBox(height: Gap.x16),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Deskripsi'),
                maxLines: 3,
                onSaved: (v) => _deskripsi = (v ?? '').trim(),
              ),
              const SizedBox(height: Gap.x16),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Harga (Rp)',
                  hintText: '35000',
                ),
                keyboardType: TextInputType.number,
                validator: (v) => (int.tryParse(v ?? '', radix: 10) ?? 0) <= 0
                    ? 'Masukkan harga dalam rupiah, misalnya 35000.'
                    : null,
                onSaved: (v) => _harga = int.parse(v!, radix: 10),
              ),
              const SizedBox(height: Gap.x24),
              FilledButton(
                onPressed: _memilihFoto
                    ? null
                    : () {
                        if (!_form.currentState!.validate()) return;
                        _form.currentState!.save();
                        Navigator.pop(
                          context,
                          MenuPaket(
                            _nama,
                            _deskripsi,
                            _harga,
                            '',
                            fotoPilihan: _foto,
                          ),
                        );
                      },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KelolaTempatTabState extends State<KelolaTempatTab> {
  Future<void> _bukaRuang([Room? asal]) async {
    final hasil = await Navigator.pushNamed(
      context,
      Routes.mitraEditRuang,
      arguments: asal,
    );
    if (!mounted || hasil is! Room) return;
    setState(() {
      if (asal == null) {
        kingKong.rooms.add(hasil);
      } else {
        kingKong.rooms[kingKong.rooms.indexOf(asal)] = hasil;
      }
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Ruang disimpan')));
  }

  @override
  Widget build(BuildContext context) {
    final v = kingKong;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Text('Tempat saya', style: AppText.h1),
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Photo(v.foto, height: 140, width: double.infinity, radius: 0),
                Padding(
                  padding: const EdgeInsets.all(Gap.x16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(v.nama, style: AppText.h2)),
                          TextButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              Routes.mitraDataTempat,
                            ),
                            icon: const Icon(LucideIcons300.pencil, size: 16),
                            label: const Text('Ubah'),
                          ),
                        ],
                      ),
                      IconLine(LucideIcons300.mapPin, v.alamat),
                      const SizedBox(height: 4),
                      IconLine(LucideIcons300.clock, v.jamBuka),
                      const SizedBox(height: 4),
                      IconLine(
                        Icons.star_rounded,
                        '${v.rating.toStringAsFixed(1).replaceAll('.', ',')} · ${v.ulasan} ulasan',
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x24),
          SectionHeader(
            title: 'Ruang',
            action: '+ Tambah',
            onAction: () => _bukaRuang(),
          ),
          Text(
            'Matikan saklar untuk menyembunyikan ruang dari panitia sementara.',
            style: AppText.caption.muted,
          ),
          const SizedBox(height: Gap.x8),
          for (final r in v.rooms) ...[
            AppCard(
              onTap: () => _bukaRuang(r),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Opacity(
                    opacity: r.aktif ? 1 : 0.45,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image(
                        image: r.foto,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: Gap.x12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ruang ${r.nama}', style: AppText.h3),
                        Text(
                          r.kapasitas,
                          style: AppText.caption.copyWith(fontSize: 13),
                        ),
                        Text(
                          '${r.sewaPerJam == 0 ? 'Gratis sewa' : '${rupiahShort(r.sewaPerJam)}/jam'} · min. ${rupiahShort(r.minOrderPerOrang)}/org',
                          style: AppText.label.tint(AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  // Saklar diberi keterangan supaya jelas artinya: ruang
                  // nonaktif tidak tampil dan tidak bisa dipesan panitia.
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: r.aktif,
                        onChanged: (x) => setState(
                          () => kingKong.rooms[kingKong.rooms.indexOf(r)] = r
                              .denganStatus(x),
                        ),
                      ),
                      Text(
                        r.aktif ? 'Tampil' : 'Disembunyikan',
                        style: AppText.label.tint(
                          r.aktif ? AppColors.success : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.x8),
          ],
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuTile(
                  icon: LucideIcons300.tag,
                  title: 'Promo jam sepi',
                  subtitle: '1 promo aktif · 14.00–17.00 −10%',
                  onTap: () => Navigator.pushNamed(context, Routes.mitraPromo),
                ),
                ValueListenableBuilder<List<MenuPaket>>(
                  valueListenable: _menuMitra,
                  builder: (_, menu, _) => MenuTile(
                    icon: LucideIcons300.utensils,
                    title: 'Menu & paket',
                    subtitle: '${menu.length} paket',
                    onTap: () =>
                        Navigator.pushNamed(context, Routes.mitraMenuPaket),
                  ),
                ),
                ValueListenableBuilder<List<ImageProvider>>(
                  valueListenable: fotoTempat,
                  builder: (_, daftar, _) => MenuTile(
                    icon: LucideIcons300.image,
                    title: 'Foto tempat',
                    subtitle: '${daftar.length} foto',
                    onTap: () =>
                        Navigator.pushNamed(context, Routes.mitraFotoTempat),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// M11 · Edit (atau tambah) ruang.
class EditRuangScreen extends StatefulWidget {
  const EditRuangScreen({super.key, this.room});
  final Room? room;

  @override
  State<EditRuangScreen> createState() => _EditRuangScreenState();
}

class _EditRuangScreenState extends State<EditRuangScreen> {
  final _pilihanFoto = [...fotoTempat.value];
  bool _memilihFoto = false;

  Future<void> _tambahFotoRuang() async {
    setState(() => _memilihFoto = true);
    try {
      final data = await bacaFotoTempat(context, ImageSource.gallery);
      if (data == null || !mounted) return;
      setState(() {
        _fotoRuang = MemoryImage(data);
        _pilihanFoto.insert(0, _fotoRuang);
      });
    } finally {
      if (mounted) setState(() => _memilihFoto = false);
    }
  }

  late ImageProvider _fotoRuang =
      widget.room?.foto ?? AssetImage(kingKong.foto);
  late int _min = widget.room?.kapasitasMin ?? 10;
  late int _maks = widget.room?.kapasitasMaks ?? 20;
  late int _maksJam = widget.room?.maksJam ?? 2;
  late final _fas = {
    ...?widget.room?.fasilitas,
    if (widget.room == null) ...[
      Fasilitas.privat,
      Fasilitas.proyektor,
      Fasilitas.colokan,
    ],
  };
  late bool _aktif = widget.room?.aktif ?? true;
  late String _nama = widget.room?.nama ?? '';
  late String _sewa = widget.room?.sewaPerJam.toString() ?? '';
  late String _minimum = widget.room?.minOrderPerOrang.toString() ?? '';

  int? _jumlah(String input) {
    final angka = input.trim();
    if (angka.isEmpty) return 0;
    if (!RegExp(r'^(?:[0-9]+|[0-9]{1,3}(?:\.[0-9]{3})+)$').hasMatch(angka)) {
      return null;
    }
    return int.tryParse(angka.replaceAll('.', ''));
  }

  void _simpan() {
    final nama = _nama.trim();
    final sewa = _jumlah(_sewa);
    final minimum = _jumlah(_minimum);
    String? pesan;
    if (nama.isEmpty) {
      pesan = 'Isi nama ruang terlebih dahulu.';
    } else if (kingKong.rooms.any(
      (r) => r != widget.room && r.nama.toLowerCase() == nama.toLowerCase(),
    )) {
      pesan = 'Nama ruang sudah digunakan.';
    } else if (sewa == null || minimum == null) {
      pesan = 'Isi tarif dengan angka rupiah, misalnya 30.000.';
    }
    if (pesan != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(pesan)));
      return;
    }
    if (!fotoTempat.value.contains(_fotoRuang)) {
      fotoTempat.value = [_fotoRuang, ...fotoTempat.value];
    }
    Navigator.pop(
      context,
      Room(
        idJadwal: widget.room?.idJadwal ?? Object(),
        nama: nama,
        kapasitasMin: _min,
        kapasitasMaks: _maks,
        sewaPerJam: sewa!,
        minOrderPerOrang: minimum!,
        maksJam: _maksJam,
        foto: _fotoRuang,
        fasilitas: _fas.toList(),
        aktif: _aktif,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    return Scaffold(
      appBar: TopBar(title: r == null ? 'Tambah ruang' : 'Ubah ruang'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          LabeledField(
            label: 'Nama ruang',
            onChanged: (v) => _nama = v,
            initialValue: r?.nama,
            hint: 'Contoh: VIP Lantai 2',
            icon: LucideIcons300.armchair,
          ),
          const SizedBox(height: Gap.x20),
          Text('Foto ruang', style: AppText.bodyMedium),
          const SizedBox(height: Gap.x8),
          SizedBox(
            height: 84 + Gap.x16,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: Gap.x16),
              itemCount: _pilihanFoto.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: Gap.x8),
              itemBuilder: (_, index) {
                if (index == 0) {
                  return SizedBox(
                    width: 84,
                    child: OutlinedButton(
                      onPressed: _memilihFoto ? null : _tambahFotoRuang,
                      child: _memilihFoto
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.add,
                              semanticLabel: 'Tambah foto dari perangkat',
                            ),
                    ),
                  );
                }
                final foto = _pilihanFoto[index - 1];
                final dipilih = _fotoRuang == foto;
                return Semantics(
                  button: true,
                  selected: dipilih,
                  label: 'Foto ruang $index',
                  child: GestureDetector(
                    onTap: () => setState(() => _fotoRuang = foto),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          Image(
                            image: foto,
                            width: 108,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
                          if (dipilih)
                            const Positioned(
                              right: 4,
                              top: 4,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: AppColors.primary,
                                child: Icon(
                                  Icons.check,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: Gap.x20),
          Text('Kapasitas', style: AppText.bodyMedium),
          const SizedBox(height: Gap.x8),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Minimal', style: AppText.body)),
                    QtyStepper(
                      value: _min,
                      max: _maks,
                      onChanged: (v) => setState(() => _min = v),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.x12),
                Row(
                  children: [
                    Expanded(child: Text('Maksimal', style: AppText.body)),
                    QtyStepper(
                      value: _maks,
                      min: _min,
                      onChanged: (v) => setState(() => _maks = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x20),
          Row(
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Sewa per jam',
                  onChanged: (v) => _sewa = v,
                  initialValue: r == null
                      ? ''
                      : rupiah(r.sewaPerJam, withPrefix: false),
                  hint: '0 = gratis',
                  icon: LucideIcons300.wallet,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(
                child: LabeledField(
                  label: 'Min. order/orang',
                  onChanged: (v) => _minimum = v,
                  initialValue: r == null
                      ? ''
                      : rupiah(r.minOrderPerOrang, withPrefix: false),
                  icon: LucideIcons300.utensils,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Maks durasi per booking',
                  style: AppText.bodyMedium,
                ),
              ),
              QtyStepper(
                value: _maksJam,
                max: 6,
                suffix: 'jam',
                onChanged: (v) => setState(() => _maksJam = v),
              ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          Text('Fasilitas', style: AppText.bodyMedium),
          const SizedBox(height: Gap.x8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in Fasilitas.values)
                PillChip(
                  label: f.label,
                  icon: FacilityChip.iconOf(f),
                  selected: _fas.contains(f),
                  onTap: () => setState(
                    () => _fas.contains(f) ? _fas.remove(f) : _fas.add(f),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.x16,
              vertical: Gap.x8,
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
              title: Text('Tampilkan ke panitia', style: AppText.bodyMedium),
              subtitle: Text(
                'Matikan kalau ruang sedang tidak bisa dipesan.',
                style: AppText.caption,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _memilihFoto ? null : _simpan,
          child: const Text('Simpan ruang'),
        ),
      ),
    );
  }
}

/// M12 · Daftar promo jam sepi.
class PromoScreen extends StatefulWidget {
  const PromoScreen({super.key});

  @override
  State<PromoScreen> createState() => _PromoScreenState();
}

class _PromoScreenState extends State<PromoScreen> {
  final _promo = [
    ('14.00–17.00 −10%', 'Sen–Jum · Semua ruang', true, '6 booking bulan ini'),
    (
      '10.00–12.00 −15%',
      'Sab–Min · Ruang Reguler',
      false,
      'Belum pernah dipakai',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Promo jam sepi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          const InfoBanner(
            icon: LucideIcons300.sparkles,
            message: 'Promo tampil di Beranda panitia dan slotnya ditandai kuning. Cocok untuk mengisi jam siang yang sepi.',
          ),
          const SizedBox(height: Gap.x16),
          for (var i = 0; i < _promo.length; i++) ...[
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PromoBadge(_promo[i].$1),
                        const SizedBox(height: Gap.x8),
                        Text(_promo[i].$2, style: AppText.bodyMedium),
                        Text(_promo[i].$4, style: AppText.caption),
                      ],
                    ),
                  ),
                  Switch(
                    value: _promo[i].$3,
                    onChanged: (v) => setState(
                      () => _promo[i] = (
                        _promo[i].$1,
                        _promo[i].$2,
                        v,
                        _promo[i].$4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.x8),
          ],
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          onPressed: () => Navigator.pushNamed(context, Routes.mitraBuatPromo),
          icon: const Icon(LucideIcons300.plus, size: 18),
          label: const Text('Buat promo'),
        ),
      ),
    );
  }
}

/// M13 · Buat promo.
class BuatPromoScreen extends StatefulWidget {
  const BuatPromoScreen({super.key});

  @override
  State<BuatPromoScreen> createState() => _BuatPromoScreenState();
}

class _BuatPromoScreenState extends State<BuatPromoScreen> {
  RangeValues _jam = const RangeValues(14, 17);
  double _diskon = 10;
  final _hari = <String>{'Sen', 'Sel', 'Rab', 'Kam', 'Jum'};
  final _ruang = <String>{'Reguler', 'VIP', 'Privat'};

  @override
  Widget build(BuildContext context) {
    final label =
        '${jam(_jam.start.round())}–${jam(_jam.end.round())} −${_diskon.round()}%';
    return Scaffold(
      appBar: const TopBar(title: 'Buat promo'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          Text('Pratinjau', style: AppText.caption.copyWith(fontSize: 13)),
          const SizedBox(height: Gap.x8),
          Align(alignment: Alignment.centerLeft, child: PromoBadge(label)),
          const SizedBox(height: Gap.x24),
          Text('Jam promo', style: AppText.h3),
          RangeSlider(
            values: _jam,
            min: 10,
            max: 22,
            divisions: 12,
            labels: RangeLabels(jam(_jam.start.round()), jam(_jam.end.round())),
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySoft,
            onChanged: (v) => setState(
              () => _jam = v.end - v.start < 1
                  ? RangeValues(v.start, v.start + 1)
                  : v,
            ),
          ),
          const SizedBox(height: Gap.x12),
          Row(
            children: [
              Expanded(child: Text('Diskon sewa ruang', style: AppText.h3)),
              Text(
                '${_diskon.round()}%',
                style: AppText.h3.tint(AppColors.primary),
              ),
            ],
          ),
          Slider(
            value: _diskon,
            min: 5,
            max: 50,
            divisions: 9,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySoft,
            onChanged: (v) => setState(() => _diskon = v),
          ),
          const SizedBox(height: Gap.x12),
          Text('Hari', style: AppText.h3),
          const SizedBox(height: Gap.x8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final h in namaHari)
                PillChip(
                  label: h,
                  selected: _hari.contains(h),
                  onTap: () => setState(
                    () => _hari.contains(h) ? _hari.remove(h) : _hari.add(h),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          Text('Berlaku di ruang', style: AppText.h3),
          const SizedBox(height: Gap.x8),
          Wrap(
            spacing: 8,
            children: [
              for (final r in kingKong.rooms)
                PillChip(
                  label: r.nama,
                  selected: _ruang.contains(r.nama),
                  onTap: () => setState(
                    () => _ruang.contains(r.nama)
                        ? _ruang.remove(r.nama)
                        : _ruang.add(r.nama),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _hari.isEmpty || _ruang.isEmpty
              ? null
              : () {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Promo $label aktif')));
                  Navigator.pop(context);
                },
          child: const Text('Aktifkan promo'),
        ),
      ),
    );
  }
}
