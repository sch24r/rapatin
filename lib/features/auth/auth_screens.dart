import 'dart:async';

import '../../widgets/toast.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../widgets/live.dart';
import '../penyewa/renter_data.dart';
import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../domain/account.dart';
import '../../domain/enums.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../penyewa/penyewa_shell.dart';
import '../../core/validators.dart';
import '../../widgets/common.dart';

/// 02 · Pilih peran.
class PilihPeranScreen extends StatefulWidget {
  const PilihPeranScreen({super.key});

  @override
  State<PilihPeranScreen> createState() => _PilihPeranScreenState();
}

class _PilihPeranScreenState extends State<PilihPeranScreen> {
  Peran _peran = Peran.penyewa;

  @override
  Widget build(BuildContext context) {
    final penyewa = _peran == Peran.penyewa;
    return Scaffold(
      // Bisa digulir di layar pendek/teks besar; Spacer tetap mendorong
      // tombol ke bawah di layar tinggi.
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: Gap.x20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: Gap.x16),
                    const _HeroSlip(),
                    const SizedBox(height: Gap.x24),
                    Text('Masuk sebagai siapa?', style: AppText.h1),
                    const SizedBox(height: Gap.x4),
                    Text(
                      'Pilih peranmu. Satu akun hanya untuk satu peran.',
                      style: AppText.body.muted,
                    ),
                    const SizedBox(height: Gap.x20),
                    _RoleCard(
                      icon: LucideIcons300.users,
                      title: 'Penyewa',
                      desc: 'Mahasiswa atau panitia yang mencari tempat rapat',
                      selected: penyewa,
                      onTap: () => setState(() => _peran = Peran.penyewa),
                    ),
                    const SizedBox(height: Gap.x12),
                    _RoleCard(
                      icon: LucideIcons300.store,
                      title: 'Mitra',
                      desc: 'Pengelola kafe atau resto yang punya ruang rombongan',
                      selected: !penyewa,
                      onTap: () => setState(() => _peran = Peran.mitra),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () =>
                          navPush(context, Routes.login, arguments: _peran),
                      child: Text(
                        'Masuk sebagai ${penyewa ? 'Penyewa' : 'Mitra'}',
                      ),
                    ),
                    const SizedBox(height: Gap.x8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Belum punya akun?', style: AppText.body.muted),
                        TextButton(
                          onPressed: () => navPush(
                            context,
                            penyewa ? Routes.register : Routes.mitraRegister,
                          ),
                          child: const Text('Daftar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.x8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroSlip extends StatelessWidget {
  const _HeroSlip();

  @override
  Widget build(BuildContext context) {
    // Ilustrasi dekoratif berukuran tetap: tidak ikut skala teks sistem.
    return MediaQuery.withNoTextScaling(child: _kartu());
  }

  Widget _kartu() {
    return Container(
      height: 200,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: Radii.lgAll,
      ),
      child: Stack(
        children: [
          Positioned(
            left: -60,
            bottom: -90,
            child: Container(
              width: 240,
              height: 200,
              decoration: const BoxDecoration(
                color: AppColors.primaryPressed,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(Brand.logoPutih, height: 30),
                    const SizedBox(width: 10),
                    Text(
                      'RAPATIN',
                      style: AppText.h2
                          .tint(Colors.white)
                          .copyWith(letterSpacing: 2),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Satu slip,\nsemua beres.',
                  style: AppText.body
                      .tint(AppColors.primarySoft)
                      .copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
          // Slip utuh di sisi kanan, sedikit miring, dan "terselip" di
          // tepi bawah kartu: semua nilai terbaca, tidak terpotong di kanan.
          Positioned(
            right: 18,
            top: 60,
            child: Transform.rotate(
              angle: -0.06,
              child: Container(
                width: 172,
                height: 152,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'SLIP RESERVASI',
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.fade,
                            style: AppText.monoLabel.copyWith(fontSize: 8),
                          ),
                        ),
                        Text(
                          '#RPT-0427',
                          style: AppText.monoLabel.copyWith(fontSize: 8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'KING KONG RESTO',
                      style: AppText.bodyMedium.bold.copyWith(fontSize: 13),
                    ),
                    for (final (k, v) in [
                      ('Panitia', 'BEM FT'),
                      ('Jumlah', '25 orang'),
                      (
                        'Waktu',
                        tanggalPendek(appNow().add(const Duration(days: 3))),
                      ),
                    ]) ...[
                      const Divider(color: AppColors.paperLine, height: 14),
                      Row(
                        children: [
                          Text(
                            k,
                            style: AppText.caption.copyWith(fontSize: 10),
                          ),
                          const Spacer(),
                          Text(v, style: AppText.label.copyWith(fontSize: 10)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.desc,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String desc;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.primary : AppColors.border,
        padding: const EdgeInsets.all(Gap.x16),
        child: Row(
          children: [
            IconBox(
              icon,
              size: 52,
              bg: selected ? AppColors.primary : AppColors.primarySoft,
              fg: selected ? Colors.white : AppColors.primary,
            ),
            const SizedBox(width: Gap.x16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.h3),
                  Text(desc, style: AppText.caption.copyWith(fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: Gap.x8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(
                      LucideIcons300.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka form auth: back + judul + subjudul + isi + CTA.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.fields,
    required this.cta,
    this.footer,
    this.brand = true,
  });

  /// Tampilkan tanda Rapatin di atas judul (layar masuk/daftar).
  final bool brand;
  final String title;
  final String subtitle;
  final List<Widget> fields;
  final Widget cta;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: ''),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x24),
        children: [
          if (brand) ...[
            const _TandaRapatin(),
            const SizedBox(height: Gap.x24),
          ],
          Text(title, style: AppText.h1),
          const SizedBox(height: Gap.x4),
          Text(subtitle, style: AppText.body.muted),
          const SizedBox(height: Gap.x24),
          ...fields,
          const SizedBox(height: Gap.x24),
          cta,
          if (footer != null) ...[const SizedBox(height: Gap.x8), footer!],
        ],
      ),
    );
  }
}

/// Tanda Rapatin kecil di layar masuk/daftar, menyambung dari splash.
class _TandaRapatin extends StatelessWidget {
  const _TandaRapatin();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Image.asset(Brand.logoPutih, semanticLabel: 'Logo Rapatin'),
        ),
        const SizedBox(width: Gap.x12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'RAPATIN',
              style: AppText.h3.copyWith(
                letterSpacing: 2,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            Text('Satu slip, semua beres.', style: AppText.caption.muted),
          ],
        ),
      ],
    );
  }
}

/// 04 · Login (dengan state galat peran tidak cocok).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.peran, this.dari});
  final Peran peran;

  /// Tujuan setelah masuk (dari penjaga rute); null = beranda peran.
  final String? dari;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Akun demo hanya diisi otomatis saat mode demo (backend dummy).
  late final bool _demo = deps.config.demoMode && deps.auth.demoHint != null;
  late final _email = TextEditingController(
    text: !_demo
        ? ''
        : widget.peran == Peran.penyewa
        ? 'penyewa1@rapatin.id'
        : 'mitra1@rapatin.id',
  );
  late final _password = TextEditingController(
    text: _demo ? 'rapatin-demo' : '',
  );
  bool _salahPeran = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    setState(() {
      _loading = true;
      _error = null;
      _salahPeran = false;
    });
    final auth = deps.auth;
    try {
      await auth.signIn(
        email: _email.text,
        password: _password.text,
        role: widget.peran == Peran.penyewa
            ? UserRole.renter
            : UserRole.partner,
      );
      if (!mounted) return;
      final home = widget.peran == Peran.penyewa
          ? Routes.penyewa
          : Routes.mitra;
      final dari = widget.dari;
      final dariMitra =
          dari != null && (dari == Routes.mitra || dari.startsWith('/mitra/'));
      if (dari != null && dariMitra == (widget.peran == Peran.mitra)) {
        context.go(dari);
      } else {
        navGo(context, home);
      }
    } on RuleViolation catch (e) {
      if (!mounted) return;
      if (e.code == 'wrong_role') {
        setState(() => _salahPeran = true);
      } else if (e.code == 'email_confirmation_required') {
        navPush(
          context,
          Routes.cekEmail,
          arguments: (email: _email.text.trim(), peran: widget.peran),
        );
      } else {
        setState(() => _error = errorMessage(e));
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final penyewa = widget.peran == Peran.penyewa;
    final peranLain = penyewa ? 'Mitra' : 'Penyewa';
    return AuthScaffold(
      title: 'Masuk sebagai ${penyewa ? 'Penyewa' : 'Mitra'}',
      subtitle: penyewa
          ? 'Cari dan booking tempat rapat untuk panitiamu.'
          : 'Kelola booking rombongan di tempatmu.',
      fields: [
        if (_salahPeran) ...[
          InfoBanner(
            tone: BannerTone.danger,
            icon: LucideIcons300.userX,
            title: 'Akun ini terdaftar sebagai $peranLain',
            message:
                'Kembali ke pilih peran lalu masuk sebagai $peranLain, atau gunakan email lain.',
          ),
          const SizedBox(height: Gap.x16),
        ],
        if (_error != null) ...[
          InfoBanner(tone: BannerTone.danger, message: _error!),
          const SizedBox(height: Gap.x16),
        ],
        LabeledField(
          label: 'Email',
          controller: _email,
          icon: LucideIcons300.mail,
          keyboardType: TextInputType.emailAddress,
          errorText: _salahPeran ? 'Peran akun tidak cocok' : null,
          onChanged: (_) =>
              _salahPeran ? setState(() => _salahPeran = false) : null,
        ),
        const SizedBox(height: Gap.x16),
        PasswordField(controller: _password),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => navPush(context, Routes.lupaPassword),
            child: const Text('Lupa kata sandi?'),
          ),
        ),
      ],
      cta: FilledButton(
        onPressed: _loading ? null : _masuk,
        child: Text(_loading ? 'Memproses…' : 'Masuk'),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Belum punya akun?', style: AppText.body.muted),
          TextButton(
            onPressed: () => navReplace(
              context,
              penyewa ? Routes.register : Routes.mitraRegister,
            ),
            child: const Text('Daftar'),
          ),
        ],
      ),
    );
  }
}

/// 03 · Register Penyewa.
/// Layar "Cek emailmu": tampil setelah daftar/masuk saat email belum
/// dikonfirmasi, menggantikan galat di bawah kolom kata sandi.
class CekEmailScreen extends StatefulWidget {
  const CekEmailScreen({super.key, required this.email, required this.peran});

  final String email;
  final Peran peran;

  @override
  State<CekEmailScreen> createState() => _CekEmailScreenState();
}

class _CekEmailScreenState extends State<CekEmailScreen> {
  static const _jeda = 60;
  bool _mengirim = false;
  int _sisaDetik = _jeda; // email pertama baru saja dikirim saat mendaftar
  Timer? _hitungMundur;

  @override
  void initState() {
    super.initState();
    _mulaiHitung();
  }

  @override
  void dispose() {
    _hitungMundur?.cancel();
    super.dispose();
  }

  void _mulaiHitung() {
    _sisaDetik = _jeda;
    _hitungMundur?.cancel();
    _hitungMundur = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _sisaDetik <= 1) {
        t.cancel();
        if (mounted) setState(() => _sisaDetik = 0);
        return;
      }
      setState(() => _sisaDetik--);
    });
  }

  Future<void> _kirimUlang() async {
    setState(() => _mengirim = true);
    try {
      await deps.auth.resendConfirmation(widget.email);
      if (!mounted) return;
      setState(() => _mengirim = false);
      _mulaiHitung();
      showToast(context, 'Email konfirmasi dikirim ulang');
    } catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      showToast(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.email;
    return Scaffold(
      appBar: const TopBar(title: ''),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x20, Gap.x24, Gap.x20, Gap.x24),
        children: [
          const Icon(LucideIcons300.mailCheck, size: 56),
          const SizedBox(height: Gap.x24),
          Text('Cek emailmu', style: AppText.h1),
          const SizedBox(height: Gap.x8),
          Text(
            email.isEmpty
                ? 'Kami sudah mengirim tautan konfirmasi ke emailmu.'
                : 'Kami sudah mengirim tautan konfirmasi ke $email.',
            style: AppText.body.muted,
          ),
          const SizedBox(height: Gap.x8),
          Text(
            'Buka tautan itu di browser yang sama dengan tempat kamu mendaftar. '
            'Tidak ketemu? Periksa folder spam.',
            style: AppText.body.muted,
          ),
          const SizedBox(height: Gap.x24),
          FilledButton(
            onPressed: () =>
                navGo(context, Routes.login, arguments: widget.peran),
            child: const Text('Ke halaman masuk'),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: Gap.x8),
            TextButton(
              onPressed: _sisaDetik > 0 || _mengirim ? null : _kirimUlang,
              child: Text(
                _sisaDetik > 0
                    ? 'Kirim ulang dalam $_sisaDetik detik'
                    : 'Kirim ulang email konfirmasi',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _kampus = TextEditingController();
  final _sandi = TextEditingController();
  String? _galat;
  String? _galatSandi;
  bool _kirim = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _kampus, _sandi]) {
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
    if ([
      _nama,
      _email,
      _hp,
      _kampus,
      _sandi,
    ].any((c) => c.text.trim().isEmpty)) {
      setState(
        () =>
            _galat = 'Lengkapi nama, email, nomor HP, kampus, dan kata sandi.',
      );
      return;
    }
    final galatProfil = Validators.signUpProfile(
      name: _nama.text,
      phone: _hp.text,
    );
    if (galatProfil != null) {
      setState(() => _galat = galatProfil);
      return;
    }
    final galatSandi = Validators.password(_sandi.text);
    if (galatSandi != null) {
      setState(() {
        _galat = null;
        _galatSandi = galatSandi;
      });
      return;
    }
    setState(() {
      _galat = null;
      _galatSandi = null;
      _kirim = true;
    });
    try {
      await deps.auth.signUp(
        role: UserRole.renter,
        name: _nama.text,
        email: _email.text,
        password: _sandi.text,
        phone: Validators.normalizePhone(_hp.text),
        campus: _kampus.text.trim(),
      );
      if (!mounted) return;
      navPush(context, Routes.profilOrganisasi, arguments: _kampus.text.trim());
    } on RuleViolation catch (e) {
      if (!mounted) return;
      if (e.code == 'email_confirmation_required') {
        navReplace(
          context,
          Routes.cekEmail,
          arguments: (email: _email.text.trim(), peran: Peran.penyewa),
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
      title: 'Daftar sebagai Penyewa',
      subtitle: 'Untuk mahasiswa dan panitia kegiatan kampus.',
      fields: [
        // Galat umum di atas form (mis. email terdaftar), bukan di kolom sandi.
        if (_galat != null) ...[
          InfoBanner(tone: BannerTone.danger, message: _galat!),
          const SizedBox(height: Gap.x16),
        ],
        LabeledField(
          label: 'Nama lengkap',
          hint: 'Nama sesuai KTM',
          icon: LucideIcons300.user,
          controller: _nama,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Email',
          hint: 'nama@student.its.ac.id',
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
        LabeledField(
          label: 'Kampus',
          hint: 'Institut Teknologi Sepuluh Nopember',
          icon: LucideIcons300.school,
          controller: _kampus,
        ),
        const SizedBox(height: Gap.x16),
        PasswordField(
          controller: _sandi,
          errorText: _galatSandi,
          onChanged: (_) => setState(() => _galatSandi = null),
        ),
      ],
      cta: FilledButton(
        onPressed: _kirim ? null : _daftar,
        child: Text(_kirim ? 'Mendaftarkan…' : 'Daftar'),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Sudah punya akun?', style: AppText.body.muted),
          TextButton(
            onPressed: () =>
                navReplace(context, Routes.login, arguments: Peran.penyewa),
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
  }
}

/// 05 · Lupa kata sandi.
class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  static final _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const _jedaKirimUlang = 60;

  final _email = TextEditingController();
  bool _mengirim = false;

  /// Email tujuan tautan yang terakhir dikirim; null bila belum.
  String? _terkirimKe;
  bool _sudahCoba = false;
  int _sisaDetik = 0;
  Timer? _hitungMundur;

  @override
  void initState() {
    super.initState();
    keBerandaBilaSudahMasuk(context);
  }

  String get _alamat => _email.text.trim().toLowerCase();

  String? get _galat {
    if (_alamat.isEmpty) return 'Email wajib diisi';
    if (!_polaEmail.hasMatch(_alamat)) return 'Format email belum benar';
    return null;
  }

  @override
  void dispose() {
    _hitungMundur?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    FocusScope.of(context).unfocus();
    if (_galat != null) {
      setState(() => _sudahCoba = true);
      return;
    }
    setState(() => _mengirim = true);
    try {
      await deps.auth.resetPassword(_alamat);
    } catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      showToast(context, errorMessage(e), error: true);
      return;
    }
    if (!mounted) return;
    setState(() {
      _mengirim = false;
      _terkirimKe = _alamat;
      _sisaDetik = _jedaKirimUlang;
    });
    _hitungMundur?.cancel();
    _hitungMundur = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _sisaDetik <= 1) {
        t.cancel();
        if (mounted) setState(() => _sisaDetik = 0);
        return;
      }
      setState(() => _sisaDetik--);
    });
  }

  @override
  Widget build(BuildContext context) {
    final terkirim = _terkirimKe;
    return AuthScaffold(
      title: 'Lupa kata sandi',
      subtitle: 'Masukkan email akunmu. Kami kirim tautan untuk membuat kata sandi baru.',
      fields: [
        LabeledField(
          label: 'Email',
          controller: _email,
          icon: LucideIcons300.mail,
          keyboardType: TextInputType.emailAddress,
          errorText: _sudahCoba ? _galat : null,
          onChanged: (_) => setState(() {}),
        ),
        if (terkirim != null) ...[
          const SizedBox(height: Gap.x16),
          InfoBanner(
            tone: BannerTone.success,
            title: 'Tautan terkirim',
            message:
                'Kami kirim ke $terkirim. Cek kotak masuk atau folder spam. '
                'Tautan hanya berlaku sementara.',
          ),
          const SizedBox(height: Gap.x8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _sisaDetik > 0 || _mengirim ? null : _kirim,
              child: Text(
                _sisaDetik > 0
                    ? 'Kirim ulang dalam $_sisaDetik detik'
                    : 'Belum masuk? Kirim ulang',
              ),
            ),
          ),
        ],
      ],
      cta: FilledButton(
        onPressed: _mengirim
            ? null
            : terkirim != null
            ? () => navBack(context, fallback: Routes.login)
            : _kirim,
        child: _mengirim
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.onPrimary,
                ),
              )
            : Text(
                terkirim != null ? 'Kembali ke Masuk' : 'Kirim tautan reset',
              ),
      ),
    );
  }
}

/// 06 · Buat profil organisasi / Tambah organisasi.
class ProfilOrganisasiScreen extends StatefulWidget {
  const ProfilOrganisasiScreen({
    super.key,
    this.edit,
    this.tambah = false,
    this.kampus,
  });

  /// Organisasi yang diubah; null = buat/tambah baru.
  final Organization? edit;

  /// Menambah organisasi baru (bukan langkah awal pendaftaran).
  final bool tambah;

  /// Kampus dari langkah daftar (prefill).
  final String? kampus;

  @override
  State<ProfilOrganisasiScreen> createState() => _ProfilOrganisasiScreenState();
}

class _ProfilOrganisasiScreenState extends State<ProfilOrganisasiScreen> {
  String _jenis = 'BEM';
  late final TextEditingController _namaController;
  late final TextEditingController _jabatanController;
  late final TextEditingController _kampusController;
  late final TextEditingController _anggotaController;
  late final TextEditingController _anggaranController;
  Organization? _edit;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController();
    _jabatanController = TextEditingController();
    _kampusController = TextEditingController();
    _anggotaController = TextEditingController();
    _anggaranController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final arg = widget.edit;
      if (arg != null) {
        _edit = arg;
        _namaController.text = arg.name;
        _jabatanController.text = arg.position;
        _kampusController.text = arg.campus ?? '';
        _jenis = arg.type;
        _anggotaController.text = arg.groupSize?.toString() ?? '';
        _anggaranController.text = arg.budgetPerPerson == null
            ? ''
            : rupiah(arg.budgetPerPerson!, withPrefix: false);
      }
      final kampus = widget.kampus ?? deps.auth.currentUser?.campus;
      if (_edit == null && kampus != null && kampus.isNotEmpty) {
        _kampusController.text = kampus;
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _jabatanController.dispose();
    _kampusController.dispose();
    _anggotaController.dispose();
    _anggaranController.dispose();
    super.dispose();
  }

  Future<void> _simpan(bool isTambah) async {
    final nama = _namaController.text.trim();
    final jabatan = _jabatanController.text.trim();
    final kampus = _kampusController.text.trim();

    if (nama.isEmpty) {
      showToast(context, 'Nama organisasi wajib diisi');
      return;
    }
    final user = deps.auth.currentUser;
    if (user == null) return;
    final anggotaTeks = _anggotaController.text.trim();
    final anggota = anggotaTeks.isEmpty ? null : int.tryParse(anggotaTeks);
    final anggaranTeks = _anggaranController.text.trim();
    final anggaran = anggaranTeks.isEmpty ? null : angkaDariTeks(anggaranTeks);
    if ((anggotaTeks.isNotEmpty && (anggota == null || anggota < 1)) ||
        (anggaranTeks.isNotEmpty && (anggaran == null || anggaran < 0))) {
      showToast(context, 'Jumlah anggota dan anggaran harus berupa angka.');
      return;
    }
    final edit = _edit;
    final ok = await runAction(
      context,
      () async {
        final saved = await deps.organizations.save(
          Organization(
            id: edit?.id ?? '',
            ownerId: user.id,
            name: nama,
            type: _jenis,
            position: jabatan.isEmpty ? 'Anggota' : jabatan,
            campus: kampus.isEmpty ? user.campus : kampus,
            groupSize: anggota,
            budgetPerPerson: anggaran,
          ),
        );
        if (edit == null || renterData.activeOrganization?.id == saved.id) {
          renterData.selectOrganization(saved);
        }
      },
      done: edit != null
          ? 'Organisasi diperbarui.'
          : isTambah
          ? 'Organisasi "$nama" berhasil ditambahkan.'
          : null,
    );
    if (!ok || !mounted) return;
    await renterData.refresh();
    if (!mounted) return;
    if (isTambah || edit != null) {
      navBack(
        context,
        fallback: Routes.penyewa,
        arguments: PenyewaShell.tabAkun,
      );
    } else {
      navGo(context, Routes.penyewa);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTambah = widget.tambah;
    final isEdit = widget.edit != null;
    return AuthScaffold(
      brand: false,
      title: isEdit
          ? 'Ubah organisasi'
          : isTambah
          ? 'Tambah organisasi'
          : 'Profil organisasi',
      subtitle: isEdit
          ? 'Perubahan tampil di booking berikutnya; booking lama tidak berubah.'
          : isTambah
          ? 'Organisasi baru akan otomatis menjadi organisasi aktifmu.'
          : 'Nama organisasi muncul di slip reservasi dan dilihat mitra.',
      fields: [
        LabeledField(
          label: 'Nama organisasi',
          hint: 'Misal: HMD Sistem Informasi, Panitia Wisuda',
          controller: _namaController,
          icon: LucideIcons300.building2,
        ),
        const SizedBox(height: Gap.x16),
        Text('Jenis organisasi', style: AppText.bodyMedium),
        const SizedBox(height: Gap.x8),
        Wrap(
          spacing: Gap.x8,
          runSpacing: Gap.x8,
          children: [
            for (final j in const [
              'BEM',
              'HIMA',
              'UKM',
              'Kepanitiaan',
              'Lainnya',
            ])
              PillChip(
                label: j,
                selected: _jenis == j,
                onTap: () => setState(() => _jenis = j),
              ),
          ],
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Jabatanmu',
          hint: 'Misal: Ketua, Koordinator, Sekretaris',
          controller: _jabatanController,
          icon: LucideIcons300.user,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Kampus',
          hint: 'Nama kampus / perguruan tinggi',
          controller: _kampusController,
          icon: LucideIcons300.school,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Jumlah anggota (opsional)',
          hint: 'Misal: 40',
          controller: _anggotaController,
          icon: LucideIcons300.users,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: Gap.x16),
        LabeledField(
          label: 'Anggaran per orang (opsional)',
          hint: '25.000',
          controller: _anggaranController,
          icon: LucideIcons300.wallet,
          prefixText: 'Rp',
          keyboardType: TextInputType.number,
          inputFormatters: const [RupiahInputFormatter()],
        ),
      ],
      cta: FilledButton(
        onPressed: () => _simpan(isTambah),
        child: Text(
          isEdit
              ? 'Simpan perubahan'
              : isTambah
              ? 'Simpan organisasi'
              : 'Simpan dan mulai',
        ),
      ),
    );
  }
}
