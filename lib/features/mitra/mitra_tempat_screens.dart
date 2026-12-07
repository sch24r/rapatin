import 'dart:ui' as ui;

import '../../widgets/toast.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/format.dart';
import '../../core/di/service_locator.dart';
import '../../core/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import 'partner_data.dart';

/// Simpan perubahan tempat lewat repository (lalu data dimuat ulang).
Future<bool> _saveVenue(BuildContext context, Venue venue, {String? done}) =>
    runAction(context, () async => deps.venues.save(venue), done: done);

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
        showToast(context, 'Pilih foto berukuran maksimal 5 MB.');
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
      showToast(
        context,
        'Foto gagal dibuka. Periksa izin kamera atau pilih gambar lain.',
      );
    }
    return null;
  }
}

/// M10 · Kelola tempat.
class KelolaTempatTab extends StatelessWidget {
  const KelolaTempatTab({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partnerData,
    builder: (context, _) => _content(context),
  );

  Future<void> _bukaRuang(BuildContext context, [Room? asal]) =>
      Navigator.pushNamed(context, Routes.mitraEditRuang, arguments: asal);

  Widget _content(BuildContext context) {
    final v = partnerData.venue;
    if (v == null) {
      return SafeArea(
        child: EmptyState(
          icon: LucideIcons300.store,
          title: 'Belum ada tempat',
          message: 'Daftarkan tempatmu agar panitia bisa memesan.',
          action: 'Daftarkan tempat',
          onAction: () => Navigator.pushNamed(context, Routes.mitraDataTempat),
        ),
      );
    }
    final aktifPromo = v.promos.where((p) => p.isActive).toList();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Text('Tempat saya', style: AppText.h1),
          const SizedBox(height: Gap.x16),
          if (v.verification != VerificationStatus.verified) ...[
            InfoBanner(
              tone: v.verification == VerificationStatus.rejected
                  ? BannerTone.danger
                  : BannerTone.warning,
              title: v.verification == VerificationStatus.rejected
                  ? 'Tempat ditolak'
                  : 'Menunggu verifikasi admin',
              message: v.verification == VerificationStatus.rejected
                  ? '${v.verificationNote ?? 'Perbaiki data'}. Simpan ulang data tempat untuk diajukan lagi.'
                  : 'Tempat belum tampil ke panitia sampai admin menyetujui.',
            ),
            const SizedBox(height: Gap.x16),
          ],
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Photo(
                  v.coverPhoto,
                  height: 140,
                  width: double.infinity,
                  radius: 0,
                ),
                Padding(
                  padding: const EdgeInsets.all(Gap.x16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(v.name, style: AppText.h2)),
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
                      IconLine(LucideIcons300.mapPin, v.address),
                      const SizedBox(height: 4),
                      IconLine(LucideIcons300.clock, v.openLabel),
                      const SizedBox(height: 4),
                      IconLine(
                        Icons.star_rounded,
                        '${ratingText(v.rating)} · ${v.ratingCount} ulasan',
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
            onAction: () => _bukaRuang(context),
          ),
          Text(
            'Matikan saklar untuk menyembunyikan ruang dari panitia sementara.',
            style: AppText.caption.muted,
          ),
          const SizedBox(height: Gap.x8),
          for (final r in v.rooms) ...[
            AppCard(
              onTap: () => _bukaRuang(context, r),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Opacity(
                    opacity: r.isActive ? 1 : 0.45,
                    child: Photo(
                      r.photo ?? v.coverPhoto,
                      width: 56,
                      height: 56,
                      radius: 12,
                    ),
                  ),
                  const SizedBox(width: Gap.x12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ruang ${r.name}', style: AppText.h3),
                        Text(
                          r.capacityLabel,
                          style: AppText.caption.copyWith(fontSize: 13),
                        ),
                        Text(
                          '${r.hourlyRate == 0 ? 'Gratis sewa' : '${rupiahShort(r.hourlyRate)}/jam'} · min. ${rupiahShort(r.minOrderPerPerson)}/org',
                          style: AppText.label.tint(AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: r.isActive,
                        onChanged: (x) => _saveVenue(
                          context,
                          v.copyWith(
                            rooms: [
                              for (final o in v.rooms)
                                o.id == r.id ? o.copyWith(isActive: x) : o,
                            ],
                          ),
                        ),
                      ),
                      Text(
                        r.isActive ? 'Tampil' : 'Disembunyikan',
                        style: AppText.label.tint(
                          r.isActive ? AppColors.success : AppColors.textMuted,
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
                  subtitle: aktifPromo.isEmpty
                      ? 'Belum ada promo aktif'
                      : '${aktifPromo.length} promo aktif · ${_promoLabel(aktifPromo.first)}',
                  onTap: () => Navigator.pushNamed(context, Routes.mitraPromo),
                ),
                MenuTile(
                  icon: LucideIcons300.utensils,
                  title: 'Menu & paket',
                  subtitle: '${v.menu.length} paket',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraMenuPaket),
                ),
                MenuTile(
                  icon: LucideIcons300.image,
                  title: 'Foto tempat',
                  subtitle: '${v.photos.length} foto',
                  onTap: () =>
                      Navigator.pushNamed(context, Routes.mitraFotoTempat),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _hm(int minute) => jamDariMenit(minute);

String _promoLabel(Promo p) =>
    '${_hm(p.startMinute)}–${_hm(p.endMinute)} −${p.percent}%';

class MitraFotoTempatScreen extends StatefulWidget {
  const MitraFotoTempatScreen({super.key});

  @override
  State<MitraFotoTempatScreen> createState() => _MitraFotoTempatScreenState();
}

class _MitraFotoTempatScreenState extends State<MitraFotoTempatScreen> {
  bool _memilih = false;

  Future<void> _tambahFoto(Venue v) async {
    setState(() => _memilih = true);
    try {
      final data = await bacaFotoTempat(context, ImageSource.gallery);
      if (mounted && data != null) {
        await _saveVenue(
          context,
          v.copyWith(photos: [photoStore.put(data), ...v.photos]),
        );
      }
    } finally {
      if (mounted) setState(() => _memilih = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: partnerData,
      builder: (context, _) {
        final v = partnerData.venue;
        if (v == null) {
          return const Scaffold(appBar: TopBar(title: 'Foto tempat'));
        }
        return Scaffold(
          appBar: const TopBar(title: 'Foto tempat'),
          bottomNavigationBar: BottomActionBar(
            child: FilledButton.icon(
              onPressed: _memilih ? null : () => _tambahFoto(v),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Tambah foto'),
            ),
          ),
          body: SafeArea(
            child: GridView.extent(
              maxCrossAxisExtent: 240,
              padding: const EdgeInsets.all(Gap.x16),
              mainAxisSpacing: Gap.x12,
              crossAxisSpacing: Gap.x12,
              children: [
                for (final (i, foto) in v.photos.indexed)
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
                                child: Image(
                                  image: photoProvider(foto),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (v.photos.length > 1)
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _saveVenue(
                                        this.context,
                                        v.copyWith(
                                          photos: [...v.photos]..removeAt(i),
                                        ),
                                        done: 'Foto dihapus.',
                                      );
                                    },
                                    child: const Text('Hapus'),
                                  ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Tutup'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    child: Image(
                      image: photoProvider(foto),
                      fit: BoxFit.cover,
                      semanticLabel: 'Foto ${v.name} ${i + 1}',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MitraMenuPaketScreen extends StatelessWidget {
  const MitraMenuPaketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: partnerData,
      builder: (context, _) {
        final v = partnerData.venue;
        if (v == null) {
          return const Scaffold(appBar: TopBar(title: 'Menu & paket'));
        }
        return Scaffold(
          appBar: const TopBar(title: 'Menu & paket'),
          bottomNavigationBar: BottomActionBar(
            child: FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Tambah menu/paket'),
              onPressed: () async {
                final paket = await Navigator.push<MenuItem>(
                  context,
                  MaterialPageRoute(builder: (_) => const _TambahMenuScreen()),
                );
                if (paket != null && context.mounted) {
                  await _saveVenue(
                    context,
                    v.copyWith(menu: [paket, ...v.menu]),
                  );
                }
              },
            ),
          ),
          body: v.menu.isEmpty
              ? const Center(child: Text('Belum ada menu atau paket.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(Gap.x16),
                  itemCount: v.menu.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.x12),
                  itemBuilder: (_, index) => Dismissible(
                    key: ValueKey(v.menu[index].id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: AppColors.dangerSoft,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: Gap.x16),
                      child: const Icon(
                        LucideIcons300.trash2,
                        color: AppColors.danger,
                      ),
                    ),
                    onDismissed: (_) => _saveVenue(
                      context,
                      v.copyWith(menu: [...v.menu]..removeAt(index)),
                    ),
                    child: MenuCard(menu: v.menu[index]),
                  ),
                ),
        );
      },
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
                  labelText: 'Harga',
                  prefixText: 'Rp',
                  hintText: '35.000',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                validator: (v) => (angkaDariTeks(v ?? '') ?? 0) <= 0
                    ? 'Masukkan harga dalam rupiah, misalnya 35.000.'
                    : null,
                onSaved: (v) => _harga = angkaDariTeks(v!)!,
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
                          MenuItem(
                            id: '',
                            venueId: partnerData.venue?.id ?? '',
                            name: _nama,
                            description: _deskripsi.isEmpty ? null : _deskripsi,
                            price: _harga,
                            photo: _foto == null
                                ? null
                                : photoStore.put(_foto!),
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

/// M11 · Edit (atau tambah) ruang.
class EditRuangScreen extends StatefulWidget {
  const EditRuangScreen({super.key, this.room});
  final Room? room;

  @override
  State<EditRuangScreen> createState() => _EditRuangScreenState();
}

class _EditRuangScreenState extends State<EditRuangScreen> {
  late final List<String> _pilihanFoto = [...?partnerData.venue?.photos];
  bool _memilihFoto = false;
  late String? _fotoRuang = widget.room?.photo ?? partnerData.venue?.coverPhoto;
  late int _min = widget.room?.capacityMin ?? 10;
  late int _maks = widget.room?.capacityMax ?? 20;
  late int _maksJam = widget.room?.maxDurationHours ?? 2;
  late final _fas = <Facility>{
    ...?widget.room?.facilities,
    if (widget.room == null) ...[
      Facility.privateRoom,
      Facility.projector,
      Facility.powerOutlet,
    ],
  };
  late bool _aktif = widget.room?.isActive ?? true;
  late String _nama = widget.room?.name ?? '';
  late String _sewa = widget.room?.hourlyRate.toString() ?? '';
  late String _minimum = widget.room?.minOrderPerPerson.toString() ?? '';
  bool _simpan_ = false;

  Future<void> _tambahFotoRuang() async {
    setState(() => _memilihFoto = true);
    try {
      final data = await bacaFotoTempat(context, ImageSource.gallery);
      if (data == null || !mounted) return;
      final path = photoStore.put(data);
      setState(() {
        _fotoRuang = path;
        _pilihanFoto.insert(0, path);
      });
    } finally {
      if (mounted) setState(() => _memilihFoto = false);
    }
  }

  int? _jumlah(String input) {
    final angka = input.trim();
    if (angka.isEmpty) return 0;
    if (!RegExp(r'^(?:[0-9]+|[0-9]{1,3}(?:\.[0-9]{3})+)$').hasMatch(angka)) {
      return null;
    }
    return int.tryParse(angka.replaceAll('.', ''));
  }

  Future<void> _simpan() async {
    final v = partnerData.venue;
    if (v == null) return;
    final nama = _nama.trim();
    final sewa = _jumlah(_sewa);
    final minimum = _jumlah(_minimum);
    String? pesan;
    if (nama.isEmpty) {
      pesan = 'Isi nama ruang terlebih dahulu.';
    } else if (v.rooms.any(
      (r) =>
          r.id != widget.room?.id && r.name.toLowerCase() == nama.toLowerCase(),
    )) {
      pesan = 'Nama ruang sudah digunakan.';
    } else if (sewa == null || minimum == null) {
      pesan = 'Isi tarif dengan angka rupiah, misalnya 30.000.';
    }
    if (pesan != null) {
      showToast(context, pesan);
      return;
    }
    final foto = _fotoRuang;
    final baru = Room(
      id: widget.room?.id ?? '',
      venueId: v.id,
      name: nama,
      capacityMin: _min,
      capacityMax: _maks,
      hourlyRate: sewa!,
      minOrderPerPerson: minimum!,
      maxDurationHours: _maksJam,
      facilities: _fas.toList(),
      photo: foto,
      isActive: _aktif,
    );
    final photos = foto != null && !v.photos.contains(foto)
        ? [foto, ...v.photos]
        : v.photos;
    setState(() => _simpan_ = true);
    final ok = await _saveVenue(
      context,
      v.copyWith(
        photos: photos,
        rooms: widget.room == null
            ? [...v.rooms, baru]
            : [for (final r in v.rooms) r.id == widget.room!.id ? baru : r],
      ),
      done: 'Ruang disimpan',
    );
    if (!mounted) return;
    setState(() => _simpan_ = false);
    if (ok) Navigator.pop(context);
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
            initialValue: r?.name,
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
                            image: photoProvider(foto),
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
                      : rupiah(r.hourlyRate, withPrefix: false),
                  hint: '0 = gratis',
                  icon: LucideIcons300.wallet,
                  prefixText: 'Rp',
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                ),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(
                child: LabeledField(
                  label: 'Min. order/orang',
                  onChanged: (v) => _minimum = v,
                  initialValue: r == null
                      ? ''
                      : rupiah(r.minOrderPerPerson, withPrefix: false),
                  icon: LucideIcons300.utensils,
                  prefixText: 'Rp',
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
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
              for (final f in Facility.values)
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
          onPressed: _memilihFoto || _simpan_ ? null : _simpan,
          child: const Text('Simpan ruang'),
        ),
      ),
    );
  }
}

/// M12 · Daftar promo jam sepi.
class PromoScreen extends StatelessWidget {
  const PromoScreen({super.key});

  String _hariLabel(Promo p) {
    final h = [...p.weekdays]..sort();
    if (h.length == 7) return 'Setiap hari';
    return h.map((d) => namaHari[d - 1]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: partnerData,
      builder: (context, _) {
        final v = partnerData.venue;
        if (v == null) {
          return const Scaffold(appBar: TopBar(title: 'Promo jam sepi'));
        }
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
              if (v.promos.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: LucideIcons300.tag,
                    title: 'Belum ada promo',
                    message: 'Buat promo untuk mengisi jam sepi.',
                  ),
                ),
              for (final p in v.promos) ...[
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PromoBadge(_promoLabel(p)),
                            const SizedBox(height: Gap.x8),
                            Text(
                              '${_hariLabel(p)} · ${p.roomIds.isEmpty ? 'Semua ruang' : '${p.roomIds.length} ruang'}',
                              style: AppText.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: p.isActive,
                        onChanged: (x) => _saveVenue(
                          context,
                          v.copyWith(
                            promos: [
                              for (final o in v.promos)
                                o.id == p.id ? o.copyWith(isActive: x) : o,
                            ],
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
              onPressed: () =>
                  Navigator.pushNamed(context, Routes.mitraBuatPromo),
              icon: const Icon(LucideIcons300.plus, size: 18),
              label: const Text('Buat promo'),
            ),
          ),
        );
      },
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
  final _hari = <int>{1, 2, 3, 4, 5};
  late final Set<String> _ruang = {
    for (final r in partnerData.venue?.rooms ?? const <Room>[]) r.id,
  };
  bool _simpan = false;

  Future<void> _aktifkan(String label) async {
    final v = partnerData.venue;
    if (v == null) return;
    setState(() => _simpan = true);
    final semua = _ruang.length == v.rooms.length;
    final ok = await _saveVenue(
      context,
      v.copyWith(
        promos: [
          ...v.promos,
          Promo(
            id: '',
            venueId: v.id,
            name: 'jam sepi',
            startMinute: _jam.start.round() * 60,
            endMinute: _jam.end.round() * 60,
            weekdays: _hari.toList()..sort(),
            percent: _diskon.round(),
            roomIds: semua ? const [] : _ruang.toList(),
          ),
        ],
      ),
      done: 'Promo $label aktif',
    );
    if (!mounted) return;
    setState(() => _simpan = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final v = partnerData.venue;
    final label =
        '${jam(_jam.start.round())}–${jam(_jam.end.round())} −${_diskon.round()}%';
    final minJam = ((v?.openMinute ?? 600) / 60).ceil().toDouble();
    final maxJam = ((v?.closeMinute ?? 1320) / 60).floor().toDouble();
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
            values: RangeValues(
              _jam.start.clamp(minJam, maxJam),
              _jam.end.clamp(minJam, maxJam),
            ),
            min: minJam,
            max: maxJam,
            divisions: (maxJam - minJam).round(),
            labels: RangeLabels(jam(_jam.start.round()), jam(_jam.end.round())),
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySoft,
            onChanged: (x) => setState(
              () => _jam = x.end - x.start < 1
                  ? RangeValues(x.start, x.start + 1)
                  : x,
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
            onChanged: (x) => setState(() => _diskon = x),
          ),
          const SizedBox(height: Gap.x12),
          Text('Hari', style: AppText.h3),
          const SizedBox(height: Gap.x8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var d = 1; d <= 7; d++)
                PillChip(
                  label: namaHari[d - 1],
                  selected: _hari.contains(d),
                  onTap: () => setState(
                    () => _hari.contains(d) ? _hari.remove(d) : _hari.add(d),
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
              for (final r in v?.rooms ?? const <Room>[])
                PillChip(
                  label: r.name,
                  selected: _ruang.contains(r.id),
                  onTap: () => setState(
                    () => _ruang.contains(r.id)
                        ? _ruang.remove(r.id)
                        : _ruang.add(r.id),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _hari.isEmpty || _ruang.isEmpty || _simpan
              ? null
              : () => _aktifkan(label),
          child: const Text('Aktifkan promo'),
        ),
      ),
    );
  }
}
