import '../../core/format.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/validators.dart';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../widgets/bank_dropdown.dart';
import '../../core/di/service_locator.dart';
import '../../core/photo_store.dart';
import '../../core/storage/file_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/errors.dart';
import '../../widgets/toast.dart';
import '../../domain/bank_account.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import '../auth/auth_screens.dart';
import 'mitra_tempat_screens.dart';
import 'partner_data.dart';

/// M01 · Daftar Mitra.
class MitraRegisterScreen extends StatefulWidget {
  const MitraRegisterScreen({super.key});

  @override
  State<MitraRegisterScreen> createState() => _MitraRegisterScreenState();
}

class _MitraRegisterScreenState extends State<MitraRegisterScreen> {
  final _nama = TextEditingController();
  final _usaha = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _sandi = TextEditingController();
  String? _galat;
  bool _kirim = false;

  @override
  void dispose() {
    for (final c in [_nama, _usaha, _email, _hp, _sandi]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    keBerandaBilaSudahMasuk(context);
  }

  Future<void> _daftar() async {
    final galatProfil = Validators.signUpProfile(
      name: _nama.text,
      phone: _hp.text,
    );
    if ([
      _nama,
      _usaha,
      _email,
      _hp,
      _sandi,
    ].any((c) => c.text.trim().isEmpty)) {
      setState(
        () => _galat =
            'Lengkapi nama, nama usaha, email, nomor HP, dan kata sandi.',
      );
      return;
    }
    if (galatProfil != null) {
      setState(() => _galat = galatProfil);
      return;
    }
    setState(() {
      _galat = null;
      _kirim = true;
    });
    try {
      await deps.auth.signUp(
        role: UserRole.partner,
        name: _nama.text,
        email: _email.text,
        password: _sandi.text,
        phone: Validators.normalizePhone(_hp.text),
      );
      if (!mounted) return;
      navReplace(
        context,
        Routes.mitraDataTempat,
        arguments: _usaha.text.trim(),
      );
    } on RuleViolation catch (e) {
      if (!mounted) return;
      if (e.code == 'email_confirmation_required') {
        navReplace(
          context,
          Routes.cekEmail,
          arguments: (email: _email.text.trim(), peran: Peran.mitra),
        );
      } else {
        setState(() => _galat = errorMessage(e));
      }
    } catch (e) {
      if (mounted) setState(() => _galat = errorMessage(e));
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Daftar sebagai Mitra',
      subtitle: 'Untuk kafe dan resto yang punya ruang rombongan.',
      fields: [
        if (_galat != null) ...[
          InfoBanner(tone: BannerTone.danger, message: _galat!),
          const SizedBox(height: Gap.x16),
        ],
        LabeledField(
          label: 'Nama pemilik/pengelola',
          hint: 'Nama lengkap',
          icon: LucideIcons300.user,
          controller: _nama,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Nama usaha',
          hint: 'Contoh: King Kong Resto',
          icon: LucideIcons300.store,
          controller: _usaha,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Email',
          hint: 'nama@usaha.id',
          icon: LucideIcons300.mail,
          keyboardType: TextInputType.emailAddress,
          controller: _email,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Nomor HP (WhatsApp)',
          hint: '08xx xxxx xxxx',
          icon: LucideIcons300.phone,
          keyboardType: TextInputType.phone,
          controller: _hp,
        ),
        const SizedBox(height: Gap.x16),
        PasswordField(controller: _sandi),
      ],
      cta: FilledButton(
        onPressed: _kirim ? null : _daftar,
        child: Text(_kirim ? 'Mendaftarkan…' : 'Lanjut isi data tempat'),
      ),
    );
  }
}

/// M02 · Data tempat & rekening pencairan. Dipakai untuk pendaftaran awal
/// dan untuk mengubah rekening pencairan dari akun mitra.
class MitraDataTempatScreen extends StatefulWidget {
  const MitraDataTempatScreen({super.key, this.initialName});

  /// Nama usaha dari langkah daftar (hanya dipakai bila tempat belum ada).
  final String? initialName;

  @override
  State<MitraDataTempatScreen> createState() => _MitraDataTempatScreenState();
}

class _MitraDataTempatScreenState extends State<MitraDataTempatScreen> {
  static const _maksFoto = 8;

  late final TextEditingController _nama;
  late final TextEditingController _alamat;
  late final TextEditingController _buka;
  late final TextEditingController _tutup;
  late final TextEditingController _noRek;
  late final TextEditingController _namaRek;
  String? _bank;
  late final List<String> _foto;
  bool _memilih = false;
  bool _simpanLagi = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    final v = partnerData.venue;
    final rek = deps.auth.currentUser?.payoutAccount;
    _nama = TextEditingController(text: v?.name ?? widget.initialName ?? '');
    _alamat = TextEditingController(text: v?.address ?? '');
    _buka = TextEditingController(text: _fmt(v?.openMinute ?? 10 * 60));
    _tutup = TextEditingController(text: _fmt(v?.closeMinute ?? 22 * 60));
    _noRek = TextEditingController(text: rek?.accountNumber ?? '');
    _namaRek = TextEditingController(
      text: rek?.accountName ?? deps.auth.currentUser?.name ?? '',
    );
    _bank = rek?.bank;
    _foto = [...?v?.photos];
  }

  @override
  void dispose() {
    for (final c in [_nama, _alamat, _buka, _tutup, _noRek, _namaRek]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _fmt(int m) => jamDariMenit(m);

  /// "10.00" / "10:00" → menit sejak tengah malam; null bila tidak valid.
  static int? _menit(String t) {
    final m = RegExp(r'^(\d{1,2})[.:](\d{2})$').firstMatch(t.trim());
    if (m == null) return null;
    final h = int.parse(m[1]!), mm = int.parse(m[2]!);
    if (h > 24 || mm > 59 || (h == 24 && mm > 0)) return null;
    return h * 60 + mm;
  }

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
      if (mounted && data != null) {
        final path = await deps.storage.upload(StorageBucket.venueAssets, data);
        if (mounted) setState(() => _foto.add(path));
      }
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _memilih = false);
    }
  }

  Future<void> _simpan() async {
    final buka = _menit(_buka.text), tutup = _menit(_tutup.text);
    final noRek = _noRek.text.replaceAll(RegExp(r'\D'), '');
    String? galat;
    if (_nama.text.trim().isEmpty || _alamat.text.trim().isEmpty) {
      galat = 'Nama tempat dan alamat wajib diisi.';
    } else if (buka == null || tutup == null || tutup <= buka) {
      galat = 'Jam buka/tutup tidak valid. Contoh: 10.00 dan 22.00.';
    } else if (_foto.isEmpty) {
      galat = 'Tambahkan minimal 1 foto tempat.';
    } else if (_bank == null) {
      galat = 'Pilih bank atau e-wallet untuk pencairan.';
    } else if (Validators.accountNumber(noRek) != null ||
        !Validators.accountNameOk(_namaRek.text)) {
      galat =
          'Isi nomor rekening (8–20 angka) dan nama pemilik rekening (minimal ${Validators.minAccountName} huruf).';
    }
    if (galat != null) {
      setState(() => _galat = galat);
      return;
    }
    setState(() {
      _galat = null;
      _simpanLagi = true;
    });
    final existing = partnerData.venue;
    final alamat = _alamat.text.trim();
    final ok = await runAction(context, () async {
      await deps.auth.updatePayoutAccount(
        BankAccount(
          bank: _bank!,
          accountNumber: noRek,
          accountName: _namaRek.text.trim(),
        ),
      );
      final base =
          existing ??
          Venue(
            id: '',
            partnerId: '',
            name: '',
            area: '',
            address: '',
            openMinute: 0,
            closeMinute: 0,
          );
      await deps.venues.saveVenue(
        base.copyWith(
          name: _nama.text.trim(),
          address: alamat,
          area: existing?.area.isNotEmpty == true
              ? existing!.area
              : alamat.split(',').last.trim(),
          openMinute: buka!,
          closeMinute: tutup!,
          photos: List.unmodifiable(_foto),
        ),
      );
    });
    if (!mounted) return;
    setState(() => _simpanLagi = false);
    if (ok) {
      navGo(context, Routes.mitra);
    }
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
          LabeledField(
            label: 'Nama tempat',
            controller: _nama,
            icon: LucideIcons300.store,
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Alamat',
            controller: _alamat,
            hint: 'Jl. Raya Gubeng No. 12, Surabaya',
            icon: LucideIcons300.mapPin,
            maxLines: 2,
          ),
          const SizedBox(height: Gap.x16),
          Row(
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Jam buka',
                  controller: _buka,
                  icon: LucideIcons300.clock,
                ),
              ),
              const SizedBox(width: Gap.x12),
              Expanded(
                child: LabeledField(
                  label: 'Jam tutup',
                  controller: _tutup,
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
                            image: photoProvider(f),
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
          BankDropdown(
            label: 'Bank',
            value: _bank,
            onChanged: (b) => setState(() => _bank = b),
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: Validators.isEwallet(_bank)
                ? 'Nomor HP e-wallet'
                : 'Nomor rekening',
            controller: _noRek,
            icon: LucideIcons300.wallet,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Nama pemilik rekening',
            controller: _namaRek,
            icon: LucideIcons300.user,
          ),
          const SizedBox(height: Gap.x16),
          if (_galat != null) ...[
            Text(_galat!, style: AppText.caption.tint(AppColors.danger)),
            const SizedBox(height: Gap.x12),
          ],
          const InfoBanner(
            message: 'Fee Rapatin flat Rp20.000 per booking lunas, dipotong otomatis saat pencairan.',
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: _simpanLagi ? null : _simpan,
          child: Text(_simpanLagi ? 'Menyimpan…' : 'Simpan dan mulai'),
        ),
      ),
    );
  }
}
