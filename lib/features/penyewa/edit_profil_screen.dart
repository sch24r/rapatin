import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/theme/app_colors.dart';
import '../../core/di/service_locator.dart';
import '../../core/storage/file_storage.dart';
import '../../domain/account.dart';
import '../../app.dart';
import 'penyewa_shell.dart';
import '../../widgets/common.dart';
import '../../widgets/foto_profil.dart';
import '../../widgets/live.dart';

/// 20b · Edit profil Penyewa: foto, nama, email, nomor HP, kampus.
class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key});

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  late final Profile _profil = deps.auth.currentUser!;
  late _Draf _awal = _Draf(
    nama: _profil.name,
    email: _profil.email,
    hp: _profil.phone ?? '',
    kampus: _profil.campus ?? '',
    foto: _profil.avatarPath == null
        ? null
        : deps.storage.bytesOf(_profil.avatarPath!),
  );
  late final _nama = TextEditingController(text: _awal.nama);
  late final _email = TextEditingController(text: _awal.email);
  late final _hp = TextEditingController(text: _awal.hp);
  late final _kampus = TextEditingController(text: _awal.kampus);
  late Uint8List? _fotoNilai = _awal.foto;
  // Diubah pengguna (ganti/hapus) sebelum unduhan foto lama selesai.
  bool _fotoDisentuh = false;
  Uint8List? get _foto => _fotoNilai;
  set _foto(Uint8List? v) {
    _fotoNilai = v;
    _fotoDisentuh = true;
  }

  /// Galat baru ditampilkan setelah user mencoba menyimpan.
  bool _sudahCoba = false;

  @override
  void initState() {
    super.initState();
    _muatFotoLama();
  }

  /// Foto di Storage jarak jauh belum ada di memori: unduh lalu jadikan
  /// draf awal (bukan perubahan).
  Future<void> _muatFotoLama() async {
    final path = _profil.avatarPath;
    if (path == null || _fotoDisentuh) return;
    final Uint8List? b;
    try {
      b = await deps.storage.read(path);
    } catch (_) {
      return; // gagal unduh: foto tetap kosong, bisa diganti manual
    }
    if (!mounted || b == null || _fotoDisentuh) return;
    setState(() {
      _awal = _awal.denganFoto(b);
      _fotoNilai = b;
    });
  }

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _kampus]) {
      c.dispose();
    }
    super.dispose();
  }

  _Draf get _draf => _Draf(
    nama: _nama.text.trim().replaceAll(RegExp(r'\s+'), ' '),
    email: _email.text.trim().toLowerCase(),
    hp: _hp.text.replaceAll(RegExp(r'[\s-]'), ''),
    kampus: _kampus.text.trim(),
    foto: _foto,
  );

  bool get _berubah {
    final d = _draf;
    return d.nama != _awal.nama ||
        d.email != _awal.email ||
        d.hp != _awal.hp ||
        d.kampus != _awal.kampus ||
        !identical(d.foto, _awal.foto);
  }

  static final _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _polaHp = RegExp(r'^(\+62|62|0)8\d{7,11}$');

  String? get _galatNama {
    final n = _draf.nama;
    if (n.isEmpty) return 'Nama wajib diisi';
    if (n.length < 3) return 'Nama terlalu pendek';
    return null;
  }

  String? get _galatEmail {
    final e = _draf.email;
    if (e.isEmpty) return 'Email wajib diisi';
    if (!_polaEmail.hasMatch(e)) return 'Format email belum benar';
    return null;
  }

  String? get _galatHp {
    final h = _draf.hp;
    if (h.isEmpty) return 'Nomor HP wajib diisi';
    if (!_polaHp.hasMatch(h)) {
      return 'Pakai nomor HP Indonesia, mis. 0812xxxxxxx';
    }
    return null;
  }

  String? get _galatKampus =>
      _draf.kampus.isEmpty ? 'Kampus wajib diisi' : null;

  bool get _valid =>
      _galatNama == null &&
      _galatEmail == null &&
      _galatHp == null &&
      _galatKampus == null;

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (!_valid) {
      setState(() => _sudahCoba = true);
      return;
    }
    final d = _draf;
    final ok = await runAction(context, () async {
      final avatar = identical(d.foto, _awal.foto)
          ? _profil.avatarPath
          : (d.foto == null
                ? null
                : await deps.storage.upload(StorageBucket.avatars, d.foto!));
      await deps.auth.updateProfile(
        _profil.copyWith(
          name: d.nama,
          email: d.email,
          phone: d.hp,
          campus: d.kampus,
          avatarPath: avatar,
        ),
      );
      // Foto lama yang diganti/dihapus dibersihkan dari storage.
      final lama = _profil.avatarPath;
      if (lama != null && lama != avatar) {
        try {
          await deps.storage.delete(lama);
        } catch (_) {
          // profil sudah tersimpan; berkas yatim bisa dibersihkan belakangan
        }
      }
    }, done: 'Profil disimpan');
    if (ok && mounted) {
      navBack(
        context,
        fallback: Routes.penyewa,
        arguments: PenyewaShell.tabAkun,
      );
    }
  }

  Future<bool> _bolehKeluar() async =>
      !_berubah || await konfirmasiBuangPerubahan(context);

  @override
  Widget build(BuildContext context) {
    final d = _draf;
    return PopScope(
      canPop: !_berubah,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _bolehKeluar() && context.mounted) {
          navBack(
            context,
            fallback: Routes.penyewa,
            arguments: PenyewaShell.tabAkun,
          );
        }
      },
      child: Scaffold(
        appBar: const TopBar(title: 'Edit profil'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
          children: [
            Center(
              child: AvatarBisaDiubah(
                inisial: d.inisial,
                foto: _foto,
                onChanged: (f) => setState(() => _foto = f),
              ),
            ),
            const SizedBox(height: Gap.x8),
            Center(
              child: TextButton(
                onPressed: () async {
                  final hasil = await pilihFotoProfil(
                    context,
                    adaFoto: _foto != null,
                  );
                  if (hasil == null) return;
                  setState(
                    () => _foto = switch (hasil) {
                      FotoDipilih(:final bytes) => bytes,
                      FotoDihapus() => null,
                    },
                  );
                },
                child: Text(_foto == null ? 'Tambah foto' : 'Ganti foto'),
              ),
            ),
            if (_foto != null)
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() => _foto = null),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  icon: const Icon(LucideIcons300.trash2, size: 16),
                  label: const Text('Hapus foto'),
                ),
              ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Nama lengkap',
              hint: 'Nama sesuai KTM',
              icon: LucideIcons300.user,
              controller: _nama,
              errorText: _sudahCoba ? _galatNama : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Email',
              hint: 'nama@student.its.ac.id',
              icon: LucideIcons300.mail,
              keyboardType: TextInputType.emailAddress,
              controller: _email,
              readOnly: true,
              helperText:
                  'Email dipakai untuk masuk dan tidak bisa diubah di sini.',
              errorText: _sudahCoba ? _galatEmail : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Nomor HP (WhatsApp)',
              hint: '08xx xxxx xxxx',
              icon: LucideIcons300.phone,
              keyboardType: TextInputType.phone,
              controller: _hp,
              errorText: _sudahCoba ? _galatHp : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Kampus',
              hint: 'Institut Teknologi Sepuluh Nopember',
              icon: LucideIcons300.school,
              controller: _kampus,
              errorText: _sudahCoba ? _galatKampus : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x16),
            const InfoBanner(
              message: 'Nomor HP dipakai mitra untuk menghubungi PIC saat hari acara.',
            ),
          ],
        ),
        bottomNavigationBar: BottomActionBar(
          child: FilledButton(
            onPressed: _berubah ? _simpan : null,
            child: const Text('Simpan perubahan'),
          ),
        ),
      ),
    );
  }
}

class _Draf {
  const _Draf({
    required this.nama,
    required this.email,
    required this.hp,
    required this.kampus,
    required this.foto,
  });
  final String nama, email, hp, kampus;
  final Uint8List? foto;

  _Draf denganFoto(Uint8List? f) =>
      _Draf(nama: nama, email: email, hp: hp, kampus: kampus, foto: f);

  String get inisial {
    final w = nama.trim().split(RegExp(r'\s+'));
    if (w.first.isEmpty) return '?';
    if (w.length >= 2) return '${w[0][0]}${w[1][0]}'.toUpperCase();
    return (w.first.length >= 2 ? w.first.substring(0, 2) : w.first)
        .toUpperCase();
  }
}
