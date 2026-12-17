import 'dart:ui' as ui;

import '../../widgets/toast.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/format.dart';
import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/photo_picker.dart';
import '../../core/photo_store.dart';
import '../../core/storage/file_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/live.dart';
import 'mitra_shell.dart';
import 'partner_data.dart';

/// Simpan perubahan tempat lewat repository (lalu data dimuat ulang).
/// Baca foto tempat dari galeri/kamera (maks. 5 MB, divalidasi sebagai
/// gambar). Null bila batal atau gagal; pesan galat sudah ditampilkan.
Future<Uint8List?> bacaFotoTempat(
  BuildContext context,
  ImageSource sumber,
) async {
  try {
    final file = await pickPhoto(
      context,
      sumber,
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
    builder: (context, _) => DataGate(
      loading: partnerData.loading,
      error: partnerData.error,
      hasData: partnerData.hasData,
      onRetry: partnerData.refresh,
      builder: _content,
    ),
  );

  Future<void> _bukaRuang(BuildContext context, [Room? asal]) =>
      navPush(context, Routes.mitraEditRuang, arguments: asal);

  Widget _content(BuildContext context) {
    final v = partnerData.venue;
    if (v == null) {
      return SafeArea(
        child: EmptyState(
          icon: LucideIcons300.store,
          title: 'Belum ada tempat',
          message: 'Daftarkan tempatmu agar panitia bisa memesan.',
          action: 'Daftarkan tempat',
          onAction: () => navPush(context, Routes.mitraDataTempat),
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
          if (v.isArchived) ...[
            InfoBanner(
              tone: BannerTone.danger,
              title: v.archiveReason == null
                  ? 'Tempat ditutup'
                  : 'Tempat disuspend admin',
              message: v.archiveReason == null
                  ? 'Tempatmu tidak tampil dan tidak menerima booking baru. Buka kembali kapan saja lewat menu Akun.'
                  : '${v.archiveReason}. Hubungi admin Rapatin untuk membukanya kembali.',
            ),
            const SizedBox(height: Gap.x16),
          ],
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
                            onPressed: () =>
                                navPush(context, Routes.mitraDataTempat),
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
                        v.ratingCount == 0
                            ? 'Baru · belum ada ulasan'
                            : '${ratingText(v.rating)} · ${v.ratingCount} ulasan',
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x8),
          OutlinedButton.icon(
            onPressed: () => navPush(context, Routes.mitraDetailTempat),
            icon: const Icon(LucideIcons300.listChecks, size: 18),
            label: const Text('Deskripsi, fasilitas, aturan & kontak'),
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
          for (final r in v.liveRooms) ...[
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
                        onChanged: (x) => runAction(
                          context,
                          () => deps.venues.saveRoom(r.copyWith(isActive: x)),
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
                  onTap: () => navPush(context, Routes.mitraPromo),
                ),
                MenuTile(
                  icon: LucideIcons300.utensils,
                  title: 'Menu & paket',
                  subtitle: '${v.menu.length} paket',
                  onTap: () => navPush(context, Routes.mitraMenuPaket),
                ),
                MenuTile(
                  icon: LucideIcons300.image,
                  title: 'Foto tempat',
                  subtitle: '${v.photos.length} foto',
                  onTap: () => navPush(context, Routes.mitraFotoTempat),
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

  /// Hapus foto tempat dan lepaskan rujukannya di ruang/menu yang memakainya
  /// (supaya tidak menunjuk berkas yang sudah tidak ada).
  Future<void> _hapusFoto(BuildContext context, Venue v, int i) {
    final path = v.photos[i];
    return runAction(context, () async {
      for (final r in v.rooms.where((r) => r.photo == path)) {
        await deps.venues.saveRoom(r.copyWith(photo: null));
      }
      for (final m in v.menu.where((m) => m.photo == path)) {
        await deps.venues.saveMenuItem(m.copyWith(photo: null));
      }
      await deps.venues.saveVenue(
        v.copyWith(photos: [...v.photos]..removeAt(i)),
      );
      // Berkasnya ikut dihapus dari storage; galat di sini tak membatalkan.
      try {
        await deps.storage.delete(path);
      } catch (_) {}
    }, done: 'Foto dihapus.');
  }

  Future<void> _konfirmasiHapus(Venue v, int i) async {
    final ok = await confirmDialog(
      context,
      title: i == 0 ? 'Hapus foto sampul?' : 'Hapus foto ini?',
      message: [
        if (i == 0 && v.photos.length > 1)
          'Foto berikutnya jadi sampul tempat.'
        else if (v.photos.length == 1)
          'Tempat jadi tanpa foto (tampil kotak kosong untuk penyewa).',
        'Foto juga dilepas dari ruang atau menu yang memakainya dan dihapus dari penyimpanan.',
      ].join(' '),
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (ok && mounted) await _hapusFoto(context, v, i);
  }

  Future<void> _jadikanSampul(Venue v, int i) => runAction(
    context,
    () => deps.venues.saveVenue(
      v.copyWith(
        photos: [
          v.photos[i],
          for (final (j, f) in v.photos.indexed)
            if (j != i) f,
        ],
      ),
    ),
    done: 'Foto dijadikan sampul.',
  );

  Future<void> _tambahFoto(Venue v, ImageSource sumber) async {
    setState(() => _memilih = true);
    try {
      final data = await bacaFotoTempat(context, sumber);
      if (mounted && data != null) {
        await runAction(context, () async {
          final path = await deps.storage.upload(
            StorageBucket.venueAssets,
            data,
          );
          await deps.venues.saveVenue(v.copyWith(photos: [...v.photos, path]));
        });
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
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _memilih
                        ? null
                        : () => _tambahFoto(v, ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: Gap.x12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _memilih
                        ? null
                        : () => _tambahFoto(v, ImageSource.gallery),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
          ),
          body: v.photos.isEmpty
              ? const EmptyState(
                  icon: LucideIcons300.image,
                  title: 'Belum ada foto',
                  message: 'Tambahkan foto agar penyewa melihat tempatmu. Foto pertama jadi sampul.',
                )
              : SafeArea(
                  child: GridView.extent(
                    maxCrossAxisExtent: 240,
                    padding: const EdgeInsets.all(Gap.x16),
                    mainAxisSpacing: Gap.x12,
                    crossAxisSpacing: Gap.x12,
                    children: [
                      for (final (i, foto) in v.photos.indexed)
                        _KartuFotoTempat(
                          foto: foto,
                          label: 'Foto ${v.name} ${i + 1}',
                          sampul: i == 0,
                          onHapus: () => _konfirmasiHapus(v, i),
                          onJadikanSampul: i == 0
                              ? null
                              : () => _jadikanSampul(v, i),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// Kartu foto tempat: tombol hapus selalu terlihat, penanda "Sampul", dan
/// "Jadikan sampul" untuk foto lain. Ketuk = pratinjau besar.
class _KartuFotoTempat extends StatelessWidget {
  const _KartuFotoTempat({
    required this.foto,
    required this.label,
    required this.sampul,
    required this.onHapus,
    required this.onJadikanSampul,
  });

  final String foto;
  final String label;
  final bool sampul;
  final VoidCallback onHapus;
  final VoidCallback? onJadikanSampul;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (c) => Dialog(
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
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Tutup'),
                    ),
                  ],
                ),
              ),
            ),
            child: Image(
              image: photoProvider(foto),
              fit: BoxFit.cover,
              semanticLabel: label,
            ),
          ),
          if (sampul)
            Positioned(
              left: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Sampul',
                  style: AppText.caption.copyWith(color: AppColors.onPrimary),
                ),
              ),
            ),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton.filled(
              tooltip: 'Hapus foto',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.card,
                foregroundColor: AppColors.danger,
              ),
              icon: const Icon(LucideIcons300.trash2, size: 18),
              onPressed: onHapus,
            ),
          ),
          if (onJadikanSampul != null)
            Positioned(
              left: 4,
              right: 4,
              bottom: 4,
              child: FilledButton.tonal(
                onPressed: onJadikanSampul,
                child: const Text('Jadikan sampul'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Hapus menu: konfirmasi dengan dampaknya, lalu hapus + bersihkan foto khusus
/// menu dari penyimpanan. Mengembalikan true bila terhapus.
Future<bool> hapusMenuDenganKonfirmasi(
  BuildContext context,
  Venue v,
  MenuItem m,
) async {
  final ok = await confirmDialog(
    context,
    title: 'Hapus ${m.name}?',
    message: 'Menu dihapus permanen dan tidak tampil lagi untuk penyewa. Booking yang sudah ada tidak terpengaruh karena booking tidak menyimpan daftar menu. Foto menu ikut dihapus.',
    confirmLabel: 'Hapus',
    destructive: true,
  );
  if (!ok || !context.mounted) return false;
  return runAction(context, () async {
    await deps.venues.deleteMenuItem(m.id);
    // Foto khusus menu ikut dihapus; foto galeri tempat tetap.
    final f = m.photo;
    if (f != null && !v.photos.contains(f)) {
      try {
        await deps.storage.delete(f);
      } catch (_) {}
    }
  }, done: 'Menu dihapus.');
}

/// Hasil form menu: unggah & simpan dilakukan pemanggil (di bawah `runAction`).
class _HasilMenu {
  const _HasilMenu(this.item, {this.fotoBaru, this.fotoLama});
  final MenuItem item;
  final Uint8List? fotoBaru;
  final String? fotoLama;
}

class MitraMenuPaketScreen extends StatelessWidget {
  const MitraMenuPaketScreen({super.key});

  Future<void> _bukaForm(BuildContext context, [MenuItem? menu]) async {
    final hasil = await Navigator.push<_HasilMenu>(
      context,
      MaterialPageRoute(builder: (_) => _TambahMenuScreen(menu: menu)),
    );
    if (hasil != null && context.mounted) {
      await runAction(context, () async {
        // Unggah dulu; simpan; baru bersihkan foto lama. Bila simpan gagal,
        // hapus unggahan baru supaya tidak jadi berkas yatim.
        String? baru;
        if (hasil.fotoBaru case final bytes?) {
          baru = await deps.storage.upload(StorageBucket.venueAssets, bytes);
        }
        final foto = baru ?? hasil.fotoLama;
        try {
          await deps.venues.saveMenuItem(hasil.item.copyWith(photo: foto));
        } catch (_) {
          if (baru != null) await deps.storage.delete(baru).catchError((_) {});
          rethrow;
        }
        final lama = menu?.photo;
        if (lama != null && lama != foto) {
          await deps.storage.delete(lama).catchError((_) {});
        }
      }, done: menu == null ? 'Menu ditambahkan.' : 'Menu diperbarui.');
    }
  }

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
              onPressed: () => _bukaForm(context),
            ),
          ),
          body: v.menu.isEmpty
              ? const Center(child: Text('Belum ada menu atau paket.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(Gap.x16),
                  itemCount: v.menu.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.x12),
                  itemBuilder: (_, index) => GestureDetector(
                    onTap: () => _bukaForm(context, v.menu[index]),
                    child: MenuCard(menu: v.menu[index]),
                  ),
                ),
        );
      },
    );
  }
}

class _TambahMenuScreen extends StatefulWidget {
  const _TambahMenuScreen({this.menu});

  /// Null = tambah baru.
  final MenuItem? menu;

  @override
  State<_TambahMenuScreen> createState() => _TambahMenuScreenState();
}

class _TambahMenuScreenState extends State<_TambahMenuScreen> {
  final _form = GlobalKey<FormState>();
  String _nama = '', _deskripsi = '';
  int _harga = 0;
  Uint8List? _foto;
  String? _fotoLama;
  bool _memilihFoto = false;

  @override
  void initState() {
    super.initState();
    _fotoLama = widget.menu?.photo;
  }

  Future<void> _pilihFoto(ImageSource sumber) async {
    setState(() => _memilihFoto = true);
    try {
      final data = await bacaFotoTempat(context, sumber);
      if (mounted && data != null) {
        setState(() {
          _foto = data;
          _fotoLama = null;
        });
      }
    } finally {
      if (mounted) setState(() => _memilihFoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBar(
        title: widget.menu == null ? 'Tambah menu/paket' : 'Ubah menu/paket',
      ),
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
              if (_fotoLama case final lama?)
                Photo(lama, height: 160, width: double.infinity, radius: 12),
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
                  if (_foto != null || _fotoLama != null)
                    TextButton(
                      onPressed: _memilihFoto
                          ? null
                          : () => setState(() {
                              _foto = null;
                              _fotoLama = null;
                            }),
                      child: const Text('Hapus foto'),
                    ),
                ],
              ),
              if (_memilihFoto) const LinearProgressIndicator(),
              const SizedBox(height: Gap.x16),
              TextFormField(
                initialValue: widget.menu?.name,
                decoration: const InputDecoration(labelText: 'Nama menu/paket'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Isi nama menu atau paket.'
                    : null,
                onSaved: (v) => _nama = v!.trim(),
              ),
              const SizedBox(height: Gap.x16),
              TextFormField(
                initialValue: widget.menu?.description,
                decoration: const InputDecoration(labelText: 'Deskripsi'),
                maxLines: 3,
                onSaved: (v) => _deskripsi = (v ?? '').trim(),
              ),
              const SizedBox(height: Gap.x16),
              TextFormField(
                initialValue: widget.menu == null
                    ? null
                    : rupiah(widget.menu!.price, withPrefix: false),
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
                    : () async {
                        if (!_form.currentState!.validate()) return;
                        _form.currentState!.save();
                        Navigator.of(context).pop(
                          _HasilMenu(
                            MenuItem(
                              id: widget.menu?.id ?? '',
                              venueId: partnerData.venue?.id ?? '',
                              name: _nama,
                              description: _deskripsi.isEmpty
                                  ? null
                                  : _deskripsi,
                              price: _harga,
                            ),
                            fotoBaru: _foto,
                            fotoLama: _fotoLama,
                          ),
                        );
                      },
                child: const Text('Simpan'),
              ),
              if (widget.menu case final m?) ...[
                const SizedBox(height: Gap.x8),
                OutlinedButton.icon(
                  onPressed: _memilihFoto
                      ? null
                      : () async {
                          final hapus = await hapusMenuDenganKonfirmasi(
                            context,
                            partnerData.venue!,
                            m,
                          );
                          if (hapus && context.mounted) {
                            navBack(context, fallback: Routes.mitraMenuPaket);
                          }
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  icon: const Icon(LucideIcons300.trash2, size: 18),
                  label: const Text('Hapus menu'),
                ),
              ],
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
  late String? _fotoRuang = widget.room?.photo;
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

  Future<void> _tambahFotoRuang(ImageSource sumber) async {
    setState(() => _memilihFoto = true);
    try {
      final data = await bacaFotoTempat(context, sumber);
      if (data == null || !mounted) return;
      final path = await deps.storage.upload(StorageBucket.venueAssets, data);
      if (!mounted) return;
      setState(() {
        _fotoRuang = path;
        _pilihanFoto.insert(0, path);
      });
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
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
    } else if (v.liveRooms.any(
      (r) =>
          r.id != widget.room?.id && r.name.toLowerCase() == nama.toLowerCase(),
    )) {
      pesan = 'Nama ruang sudah digunakan.';
    } else if (sewa == null || minimum == null) {
      pesan = 'Isi tarif dengan angka rupiah, misalnya 30.000.';
    } else if (sewa < BookingPolicy.minRoomRate &&
        sewa != widget.room?.hourlyRate) {
      pesan = 'Sewa per jam minimal ${rupiah(BookingPolicy.minRoomRate)}.';
    } else if (minimum < BookingPolicy.minOrderPerPerson &&
        minimum != widget.room?.minOrderPerPerson) {
      pesan =
          'Minimum order per orang minimal ${rupiah(BookingPolicy.minOrderPerPerson)}.';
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
        ? [...v.photos, foto]
        : v.photos;
    setState(() => _simpan_ = true);
    final ok = await runAction(context, () async {
      if (!identical(photos, v.photos)) {
        await deps.venues.saveVenue(v.copyWith(photos: photos));
      }
      await deps.venues.saveRoom(baru);
    }, done: 'Ruang disimpan');
    if (!mounted) return;
    setState(() => _simpan_ = false);
    if (ok) {
      navBack(context, fallback: Routes.mitra, arguments: MitraShell.tabTempat);
    }
  }

  Future<void> _hapusRuang(BuildContext context, Room r) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus ${r.name}?',
      message:
          'Ruang tidak tampil lagi untuk penyewa. Riwayat booking di ruang ini tetap tersimpan. '
          'Tidak bisa dihapus selagi ada booking berjalan.',
      confirmLabel: 'Hapus ruang',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final berhasil = await runAction(
      context,
      () => deps.venues.archiveRoom(r.id),
      done: 'Ruang dihapus.',
    );
    if (berhasil && context.mounted) {
      navBack(context, fallback: Routes.mitra, arguments: MitraShell.tabTempat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    return Scaffold(
      appBar: TopBar(
        title: r == null ? 'Tambah ruang' : 'Ubah ruang',
        actions: [
          if (r != null)
            IconButton(
              tooltip: 'Hapus ruang',
              icon: const Icon(LucideIcons300.trash2, color: AppColors.danger),
              onPressed: () => _hapusRuang(context, r),
            ),
        ],
      ),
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
                    child: Column(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _memilihFoto
                                ? null
                                : () => _tambahFotoRuang(ImageSource.gallery),
                            child: _memilihFoto
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.photo_library_outlined,
                                    semanticLabel: 'Tambah foto dari galeri',
                                  ),
                          ),
                        ),
                        const SizedBox(height: Gap.x8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _memilihFoto
                                ? null
                                : () => _tambahFotoRuang(ImageSource.camera),
                            child: const Icon(
                              Icons.photo_camera_outlined,
                              semanticLabel: 'Ambil foto dengan kamera',
                            ),
                          ),
                        ),
                      ],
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
                    onTap: () =>
                        // Ketuk foto terpilih lagi = tanpa foto khusus.
                        setState(() => _fotoRuang = dipilih ? null : foto),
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
          Text(
            _fotoRuang == null
                ? 'Tanpa foto khusus: memakai foto sampul tempat. Pilih foto untuk menggantinya.'
                : 'Ketuk foto terpilih sekali lagi untuk memakai foto sampul tempat.',
            style: AppText.caption.muted,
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

  Future<void> _hapusPromo(BuildContext context, Promo p) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus promo ini?',
      message: 'Promo berhenti berlaku. Booking yang sudah memakainya tidak berubah.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await runAction(
      context,
      () => deps.venues.archivePromo(p.id),
      done: 'Promo dihapus.',
    );
  }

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
              if (v.livePromos.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: LucideIcons300.tag,
                    title: 'Belum ada promo',
                    message: 'Buat promo untuk mengisi jam sepi.',
                  ),
                ),
              for (final p in v.livePromos) ...[
                AppCard(
                  onTap: () =>
                      navPush(context, Routes.mitraBuatPromo, arguments: p),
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
                        onChanged: (x) => runAction(
                          context,
                          () => deps.venues.savePromo(p.copyWith(isActive: x)),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus promo',
                        icon: const Icon(
                          LucideIcons300.trash2,
                          size: 20,
                          color: AppColors.danger,
                        ),
                        onPressed: () => _hapusPromo(context, p),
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
              onPressed: () => navPush(context, Routes.mitraBuatPromo),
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
  const BuatPromoScreen({super.key, this.promo});

  /// Null = promo baru.
  final Promo? promo;

  @override
  State<BuatPromoScreen> createState() => _BuatPromoScreenState();
}

class _BuatPromoScreenState extends State<BuatPromoScreen> {
  late RangeValues _jam;
  late double _diskon;
  late final Set<int> _hari;
  late final Set<String> _ruang;
  late final TextEditingController _nama;
  late final TextEditingController _minTamu;
  bool _simpan = false;

  @override
  void initState() {
    super.initState();
    final p = widget.promo;
    final semuaRuang = {
      for (final r in partnerData.venue?.liveRooms ?? const <Room>[]) r.id,
    };
    _jam = p == null
        ? const RangeValues(14, 17)
        : RangeValues(p.startMinute / 60, p.endMinute / 60);
    _diskon = (p?.percent ?? 10).toDouble().clamp(5, 50);
    _hari = {
      ...(p?.weekdays ?? const [1, 2, 3, 4, 5]),
    };
    _ruang = p == null || p.roomIds.isEmpty
        ? semuaRuang
        : {...p.roomIds}.intersection(semuaRuang);
    _nama = TextEditingController(text: p?.name ?? 'jam sepi');
    _minTamu = TextEditingController(text: p?.minGuests?.toString() ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _minTamu.dispose();
    super.dispose();
  }

  Future<void> _aktifkan(String label) async {
    final v = partnerData.venue;
    if (v == null) return;
    final minTeks = _minTamu.text.trim();
    final minTamu = minTeks.isEmpty ? null : int.tryParse(minTeks);
    if (minTeks.isNotEmpty && (minTamu == null || minTamu < 1)) {
      showToast(
        context,
        'Minimal tamu diisi angka (mis. 10) atau dikosongkan.',
      );
      return;
    }
    // Jam promo selalu di dalam jam buka tempat.
    final minJam = (v.openMinute / 60).ceil();
    final maxJam = (v.closeMinute / 60).floor();
    final mulai = _jam.start.round().clamp(minJam, maxJam - 1);
    final selesai = _jam.end.round().clamp(mulai + 1, maxJam);
    setState(() => _simpan = true);
    final semua = _ruang.length == v.liveRooms.length;
    final ok = await runAction(
      context,
      () => deps.venues.savePromo(
        Promo(
          id: widget.promo?.id ?? '',
          venueId: v.id,
          isActive: widget.promo?.isActive ?? true,
          minGuests: minTamu,
          name: _nama.text.trim().isEmpty ? 'jam sepi' : _nama.text.trim(),
          startMinute: mulai * 60,
          endMinute: selesai * 60,
          weekdays: _hari.toList()..sort(),
          percent: _diskon.round(),
          roomIds: semua ? const [] : _ruang.toList(),
        ),
      ),
      done: widget.promo == null ? 'Promo $label aktif' : 'Promo diperbarui',
    );
    if (!mounted) return;
    setState(() => _simpan = false);
    if (ok) navBack(context, fallback: Routes.mitraPromo);
  }

  @override
  Widget build(BuildContext context) {
    final v = partnerData.venue;
    final label =
        '${jam(_jam.start.round())}–${jam(_jam.end.round())} −${_diskon.round()}%';
    final minJam = ((v?.openMinute ?? 600) / 60).ceil().toDouble();
    final maxJam = ((v?.closeMinute ?? 1320) / 60).floor().toDouble();
    return Scaffold(
      appBar: TopBar(title: widget.promo == null ? 'Buat promo' : 'Ubah promo'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          Text('Pratinjau', style: AppText.caption.copyWith(fontSize: 13)),
          const SizedBox(height: Gap.x8),
          Align(alignment: Alignment.centerLeft, child: PromoBadge(label)),
          const SizedBox(height: Gap.x16),
          LabeledField(label: 'Nama promo', controller: _nama, maxLength: 60),
          const SizedBox(height: Gap.x8),
          LabeledField(
            label: 'Minimal tamu (opsional)',
            controller: _minTamu,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: Gap.x16),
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
            // Minimal 1 jam, tanpa melewati jam tutup.
            onChanged: (x) => setState(
              () => _jam = x.end - x.start >= 1
                  ? x
                  : x.start + 1 <= maxJam
                  ? RangeValues(x.start, x.start + 1)
                  : RangeValues(x.end - 1, x.end),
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
              for (final r in v?.liveRooms ?? const <Room>[])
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
          child: Text(widget.promo == null ? 'Aktifkan promo' : 'Simpan'),
        ),
      ),
    );
  }
}
