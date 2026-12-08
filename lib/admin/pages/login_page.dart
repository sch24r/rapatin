import '../../core/errors.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../admin_theme.dart';
import '../admin_widgets.dart';
import '../data/auth_service.dart';

/// Halaman masuk admin. Tidak ada pendaftaran: akun admin dibuat manual.
/// Setelah berhasil, GoRouter otomatis mengarahkan ke halaman tujuan.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _sembunyikan = true;
  bool _memproses = false;
  String? _galat;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_memproses || !_form.currentState!.validate()) return;
    setState(() {
      _memproses = true;
      _galat = null;
    });
    try {
      await context.read<AuthService>().masuk(
        email: _email.text,
        sandi: _sandi.text,
      );
      TextInput.finishAutofillContext();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = errorMessage(e);
        _memproses = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final petunjuk = context.read<AuthService>().petunjuk;
    return Title(
      title: 'Masuk · Rapatin Admin',
      color: AdminColors.ink,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                      decoration: BoxDecoration(
                        color: AdminColors.panel,
                        borderRadius: AdminRadii.panelAll,
                      ),
                      child: AutofillGroup(
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const MerekRapatin(size: 40),
                              const SizedBox(height: 28),
                              Text('Masuk', style: AdminText.pageTitle),
                              const SizedBox(height: 4),
                              Text(
                                'Khusus tim operasional Rapatin.',
                                style: AdminText.caption,
                              ),
                              const SizedBox(height: 24),
                              Text('Email', style: AdminText.label),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _email,
                                enabled: !_memproses,
                                autofocus: true,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [
                                  AutofillHints.email,
                                  AutofillHints.username,
                                ],
                                style: AdminText.body,
                                decoration: const InputDecoration(
                                  hintText: 'nama@rapatin.id',
                                  prefixIcon: Icon(
                                    LucideIcons300.mail,
                                    size: 18,
                                  ),
                                ),
                                validator: (v) {
                                  final t = v?.trim() ?? '';
                                  if (t.isEmpty) return 'Email wajib diisi.';
                                  if (!t.contains('@') || !t.contains('.')) {
                                    return 'Format email belum benar.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              Text('Kata sandi', style: AdminText.label),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _sandi,
                                enabled: !_memproses,
                                obscureText: _sembunyikan,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) => _masuk(),
                                style: AdminText.body,
                                decoration: InputDecoration(
                                  hintText: 'Kata sandi',
                                  prefixIcon: const Icon(
                                    LucideIcons300.lockKeyhole,
                                    size: 18,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: _sembunyikan
                                        ? 'Tampilkan kata sandi'
                                        : 'Sembunyikan kata sandi',
                                    icon: Icon(
                                      _sembunyikan
                                          ? LucideIcons300.eye
                                          : LucideIcons300.eyeOff,
                                      size: 18,
                                    ),
                                    onPressed: () => setState(
                                      () => _sembunyikan = !_sembunyikan,
                                    ),
                                  ),
                                ),
                                validator: (v) => (v ?? '').isEmpty
                                    ? 'Kata sandi wajib diisi.'
                                    : null,
                              ),
                              if (_galat != null) ...[
                                const SizedBox(height: 16),
                                _KotakGalat(_galat!),
                              ],
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 46,
                                child: InkButton(
                                  label: _memproses ? 'Memeriksa…' : 'Masuk',
                                  icon: _memproses
                                      ? null
                                      : LucideIcons300.logIn,
                                  // Tetap aktif saat memproses (warna tidak
                                  // pudar); _masuk sendiri menolak klik ganda.
                                  onPressed: _masuk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (petunjuk != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AdminColors.accentSoft,
                          borderRadius: AdminRadii.controlAll,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons300.info,
                              size: 16,
                              color: AdminColors.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SelectableText(
                                petunjuk,
                                style: AdminText.caption.copyWith(
                                  color: AdminColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _KotakGalat extends StatelessWidget {
  const _KotakGalat(this.pesan);
  final String pesan;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AdminColors.dangerSoft,
        borderRadius: AdminRadii.controlAll,
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons300.circleAlert,
            size: 16,
            color: AdminColors.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pesan,
              style: AdminText.caption.copyWith(color: AdminColors.danger),
            ),
          ),
        ],
      ),
    ),
  );
}
