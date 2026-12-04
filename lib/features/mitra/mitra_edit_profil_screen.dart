import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/foto_profil.dart';

/// M17b · Edit profil Mitra: foto, nama, email, nomor HP, peran di tempat.
class MitraEditProfilScreen extends StatefulWidget {
  const MitraEditProfilScreen({super.key});

  @override
  State<MitraEditProfilScreen> createState() => _MitraEditProfilScreenState();
}

class _MitraEditProfilScreenState extends State<MitraEditProfilScreen> {
  late final ProfilMitra _awal = profilMitra.value;
  late final _nama = TextEditingController(text: _awal.nama);
  late final _email = TextEditingController(text: _awal.email);
  late final _hp = TextEditingController(text: _awal.hp);
  late String _peran = _awal.peran;
  late Uint8List? _foto = _awal.foto;

  /// Galat baru ditampilkan setelah user mencoba menyimpan.
  bool _sudahCoba = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp]) {
      c.dispose();
    }
    super.dispose();
  }

  ProfilMitra get _draf => ProfilMitra(
    nama: _nama.text.trim().replaceAll(RegExp(r'\s+'), ' '),
    email: _email.text.trim().toLowerCase(),
    hp: _hp.text.replaceAll(RegExp(r'[\s-]'), ''),
    peran: _peran,
    foto: _foto,
  );

  bool get _berubah {
    final d = _draf;
    return d.nama != _awal.nama ||
        d.email != _awal.email ||
        d.hp != _awal.hp ||
        d.peran != _awal.peran ||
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

  bool get _valid =>
      _galatNama == null && _galatEmail == null && _galatHp == null;

  void _simpan() {
    FocusScope.of(context).unfocus();
    if (!_valid) {
      setState(() => _sudahCoba = true);
      return;
    }
    profilMitra.value = _draf;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Profil disimpan')));
    Navigator.pop(context);
  }

  Future<void> _gantiFoto() async {
    final hasil = await pilihFotoProfil(context, adaFoto: _foto != null);
    if (hasil == null) return;
    setState(
      () => _foto = switch (hasil) {
        FotoDipilih(:final bytes) => bytes,
        FotoDihapus() => null,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _draf;
    return PopScope(
      canPop: !_berubah,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await konfirmasiBuangPerubahan(context) && mounted) nav.pop();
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
                onPressed: _gantiFoto,
                child: Text(_foto == null ? 'Tambah foto' : 'Ganti foto'),
              ),
            ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Nama lengkap',
              hint: 'Nama pengelola akun',
              icon: LucideIcons300.user,
              controller: _nama,
              errorText: _sudahCoba ? _galatNama : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Email',
              hint: 'nama@tempatmu.id',
              icon: LucideIcons300.mail,
              keyboardType: TextInputType.emailAddress,
              controller: _email,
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
            Text('Peran di tempat', style: AppText.bodyMedium),
            const SizedBox(height: Gap.x8),
            Wrap(
              spacing: Gap.x8,
              runSpacing: Gap.x8,
              children: [
                for (final p in daftarPeranMitra)
                  PillChip(
                    label: p,
                    selected: p == _peran,
                    onTap: () => setState(() => _peran = p),
                  ),
              ],
            ),
            const SizedBox(height: Gap.x16),
            const InfoBanner(
              message: 'Nomor HP dipakai panitia dan admin Rapatin untuk menghubungimu soal booking.',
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
