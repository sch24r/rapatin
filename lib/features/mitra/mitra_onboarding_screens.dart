import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../widgets/common.dart';
import '../auth/auth_screens.dart';
import 'mitra_tempat_screens.dart';

/// M01 · Daftar Mitra.
class MitraRegisterScreen extends StatelessWidget {
  const MitraRegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Daftar sebagai Mitra',
      subtitle: 'Untuk kafe dan resto yang punya ruang rombongan.',
      fields: const [
        LabeledField(
          label: 'Nama pemilik/pengelola',
          hint: 'Nama lengkap',
          icon: LucideIcons300.user,
        ),
        SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Nama usaha',
          hint: 'Contoh: King Kong Resto',
          icon: LucideIcons300.store,
        ),
        SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Email',
          hint: 'nama@usaha.id',
          icon: LucideIcons300.mail,
          keyboardType: TextInputType.emailAddress,
        ),
        SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Nomor HP (WhatsApp)',
          hint: '08xx xxxx xxxx',
          icon: LucideIcons300.phone,
          keyboardType: TextInputType.phone,
        ),
        SizedBox(height: Gap.x16),
        PasswordField(),
      ],
      cta: FilledButton(
        onPressed: () => Navigator.pushNamed(context, Routes.mitraDataTempat),
        child: const Text('Lanjut isi data tempat'),
      ),
    );
  }
}

/// M02 · Data tempat & rekening pencairan.
class MitraDataTempatScreen extends StatefulWidget {
  const MitraDataTempatScreen({super.key});

  @override
  State<MitraDataTempatScreen> createState() => _MitraDataTempatScreenState();
}

class _MitraDataTempatScreenState extends State<MitraDataTempatScreen> {
  static const _maksFoto = 8;

  /// Foto contoh dari data demo; mitra bisa menambah atau menghapus.
  final List<ImageProvider> _foto = [
    const AssetImage('assets/images/resto_vip.jpg'),
    const AssetImage('assets/images/ruang_kaca.jpg'),
  ];
  bool _memilih = false;

  Future<void> _tambahFoto() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      builder: (c) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, Gap.x12),
                child: Text('Tambah foto tempat', style: AppText.h2),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(LucideIcons300.image, size: 22),
                title: Text('Pilih dari galeri', style: AppText.bodyMedium),
                onTap: () => Navigator.pop(c, ImageSource.gallery),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(LucideIcons300.camera, size: 22),
                title: Text('Ambil foto', style: AppText.bodyMedium),
                onTap: () => Navigator.pop(c, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (sumber == null || !mounted) return;
    setState(() => _memilih = true);
    try {
      final data = await bacaFotoTempat(context, sumber);
      if (mounted && data != null) setState(() => _foto.add(MemoryImage(data)));
    } finally {
      if (mounted) setState(() => _memilih = false);
    }
  }

  void _simpan() {
    fotoTempat.value = List.unmodifiable(_foto);
    Navigator.pushNamedAndRemoveUntil(context, Routes.mitra, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final bisaTambah = _foto.length < _maksFoto;
    return Scaffold(
      appBar: const TopBar(title: 'Data tempat'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          Text('Langkah 2 dari 2', style: AppText.monoLabel),
          const SizedBox(height: Gap.x8),
          ClipRRect(
            borderRadius: Radii.pillAll,
            child: const LinearProgressIndicator(
              value: 1,
              minHeight: 6,
              backgroundColor: AppColors.primarySoft,
            ),
          ),
          const SizedBox(height: Gap.x20),
          const LabeledField(
            label: 'Nama tempat',
            initialValue: 'King Kong Resto',
            icon: LucideIcons300.store,
          ),
          const SizedBox(height: Gap.x16),
          const LabeledField(
            label: 'Alamat',
            initialValue: 'Jl. Raya Gubeng No. 12, Surabaya',
            icon: LucideIcons300.mapPin,
            maxLines: 2,
          ),
          const SizedBox(height: Gap.x16),
          const Row(
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Jam buka',
                  initialValue: '10.00',
                  icon: LucideIcons300.clock,
                ),
              ),
              SizedBox(width: Gap.x12),
              Expanded(
                child: LabeledField(
                  label: 'Jam tutup',
                  initialValue: '22.00',
                  icon: LucideIcons300.clock,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          Row(
            children: [
              Expanded(child: Text('Foto tempat', style: AppText.bodyMedium)),
              Text('${_foto.length}/$_maksFoto', style: AppText.caption.muted),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Foto ruang dan suasana. Minimal 1, tampil di halaman tempatmu.',
            style: AppText.caption.muted,
          ),
          const SizedBox(height: Gap.x8),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              children: [
                for (final (i, f) in _foto.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: Gap.x12),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image(
                            image: f,
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                            semanticLabel: 'Foto tempat ${i + 1}',
                          ),
                        ),
                        if (_foto.length > 1)
                          Positioned(
                            top: -6,
                            right: -6,
                            child: Semantics(
                              button: true,
                              label: 'Hapus foto ${i + 1}',
                              child: GestureDetector(
                                onTap: () => setState(() => _foto.removeAt(i)),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: AppColors.text,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.bg,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    LucideIcons300.x,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (bisaTambah)
                  Material(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _memilih ? null : _tambahFoto,
                      child: SizedBox(
                        width: 84,
                        height: 84,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _memilih
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    LucideIcons300.imagePlus,
                                    color: AppColors.primary,
                                  ),
                            const SizedBox(height: 4),
                            Text(
                              'Tambah',
                              style: AppText.caption.tint(AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x24),
          Text('Rekening pencairan', style: AppText.h2),
          const SizedBox(height: 4),
          Text(
            'Pendapatan bersih ditransfer ke sini setelah masa pembatalan berakhir.',
            style: AppText.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: Gap.x16),
          const LabeledField(
            label: 'Bank',
            initialValue: 'BCA',
            icon: LucideIcons300.landmark,
            suffix: Icon(LucideIcons300.chevronDown, size: 20),
          ),
          const SizedBox(height: Gap.x16),
          const LabeledField(
            label: 'Nomor rekening',
            initialValue: '0881 2948 21',
            icon: LucideIcons300.wallet,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: Gap.x16),
          const LabeledField(
            label: 'Nama pemilik rekening',
            initialValue: 'Mamed',
            icon: LucideIcons300.user,
          ),
          const SizedBox(height: Gap.x16),
          const InfoBanner(
            message: 'Fee Rapatin flat Rp20.000 per booking lunas, dipotong otomatis saat pencairan.',
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _simpan,
          child: const Text('Simpan dan mulai'),
        ),
      ),
    );
  }
}
