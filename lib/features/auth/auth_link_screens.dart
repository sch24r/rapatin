import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../core/validators.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../widgets/common.dart';
import '../../widgets/toast.dart';
import 'auth_screens.dart';

/// Tujuan tautan "reset kata sandi": sesi pemulihan sudah aktif, pengguna
/// menetapkan kata sandi baru. Selesai → langsung ke beranda; batal → keluar.
class AturSandiScreen extends StatefulWidget {
  const AturSandiScreen({super.key});

  @override
  State<AturSandiScreen> createState() => _AturSandiScreenState();
}

class _AturSandiScreenState extends State<AturSandiScreen> {
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _coba = false;
  bool _kirim = false;

  @override
  void dispose() {
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  String? get _galatBaru {
    if (_baru.text.isEmpty) return 'Kata sandi baru wajib diisi';
    return Validators.password(_baru.text);
  }

  String? get _galatUlang =>
      _ulang.text == _baru.text ? null : 'Kata sandi belum sama';

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (_galatBaru != null || _galatUlang != null) {
      setState(() => _coba = true);
      return;
    }
    setState(() => _kirim = true);
    try {
      await deps.auth.setNewPassword(_baru.text);
      if (!mounted) return;
      showToast(context, 'Kata sandi diperbarui');
      // pendingLink terhapus → router mengarahkan ke beranda.
    } catch (e) {
      if (!mounted) return;
      setState(() => _kirim = false);
      showToast(context, errorMessage(e), error: true);
    }
  }

  Future<void> _batal() async {
    try {
      await deps.auth.signOut();
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AuthScaffold(
        title: 'Buat kata sandi baru',
        subtitle:
            'Tautan dari emailmu valid. Tetapkan kata sandi baru untuk akunmu.',
        brand: false,
        fields: [
          PasswordField(
            label: 'Kata sandi baru',
            controller: _baru,
            errorText: _coba ? _galatBaru : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Gap.x16),
          PasswordField(
            label: 'Ulangi kata sandi baru',
            controller: _ulang,
            errorText: _coba ? _galatUlang : null,
            onChanged: (_) => setState(() {}),
          ),
        ],
        cta: FilledButton(
          onPressed: _kirim ? null : _simpan,
          child: _kirim
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onPrimary,
                  ),
                )
              : const Text('Simpan kata sandi'),
        ),
        footer: TextButton(
          onPressed: _kirim ? null : _batal,
          child: const Text('Batal'),
        ),
      ),
    );
  }
}

/// Tujuan tautan konfirmasi email: akun aktif dan sudah masuk.
class EmailTerkonfirmasiScreen extends StatelessWidget {
  const EmailTerkonfirmasiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nama = deps.auth.currentUser?.name;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Gap.x20,
              Gap.x32,
              Gap.x20,
              Gap.x24,
            ),
            children: [
              const Icon(LucideIcons300.circleCheck, size: 56),
              const SizedBox(height: Gap.x24),
              Text('Email terkonfirmasi', style: AppText.h1),
              const SizedBox(height: Gap.x8),
              Text(
                nama == null
                    ? 'Akunmu sudah aktif.'
                    : 'Selamat datang, $nama. Akunmu sudah aktif.',
                style: AppText.body.muted,
              ),
              const SizedBox(height: Gap.x24),
              FilledButton(
                onPressed: deps.auth.clearPendingLink,
                child: const Text('Lanjut'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tautan email tak bisa dipakai: kedaluwarsa, sudah terpakai, atau dibuka di
/// browser/perangkat yang berbeda dari yang meminta.
class TautanTidakBerlakuScreen extends StatelessWidget {
  const TautanTidakBerlakuScreen({super.key, this.alasan});

  final String? alasan;

  String get _penjelasan => switch (alasan) {
    'link_other_device' =>
      'Tautan ini harus dibuka di browser dan perangkat yang sama dengan '
          'tempat kamu memintanya. Buka lagi dari sana, atau minta tautan baru '
          'di perangkat ini.',
    'account_suspended' => 'Akun ini ditangguhkan. Hubungi admin Rapatin.',
    _ =>
      'Tautan sudah dipakai atau kedaluwarsa. Tautan email hanya berlaku '
          'sekali dan sementara. Minta tautan baru; jika email sudah terbuka '
          'otomatis oleh aplikasi email, pakai tautan terbaru saja.',
  };

  @override
  Widget build(BuildContext context) {
    void keluar(String route) {
      deps.auth.clearPendingLink();
      navGo(context, route);
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Gap.x20,
              Gap.x32,
              Gap.x20,
              Gap.x24,
            ),
            children: [
              const Icon(LucideIcons300.circleAlert, size: 56),
              const SizedBox(height: Gap.x24),
              Text('Tautan tidak berlaku', style: AppText.h1),
              const SizedBox(height: Gap.x8),
              Text(_penjelasan, style: AppText.body.muted),
              const SizedBox(height: Gap.x24),
              FilledButton(
                onPressed: () => keluar(Routes.lupaPassword),
                child: const Text('Minta tautan baru'),
              ),
              const SizedBox(height: Gap.x8),
              OutlinedButton(
                onPressed: () => keluar(Routes.login),
                child: const Text('Ke halaman masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
