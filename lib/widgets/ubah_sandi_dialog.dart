import 'package:material_ui/material_ui.dart';

import '../core/di/service_locator.dart';
import '../core/validators.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import 'common.dart';
import 'live.dart';

/// Dialog ganti kata sandi untuk akun yang sedang masuk (penyewa & mitra).
Future<void> showUbahSandiDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _UbahSandiDialog(),
);

class _UbahSandiDialog extends StatefulWidget {
  const _UbahSandiDialog();

  @override
  State<_UbahSandiDialog> createState() => _UbahSandiDialogState();
}

class _UbahSandiDialogState extends State<_UbahSandiDialog> {
  static const _minPanjang = Validators.minPassword;
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  String? get _galatBaru =>
      _baru.text.isEmpty || _baru.text.length >= _minPanjang
      ? null
      : Validators.password(_baru.text);

  String? get _galatUlang => _ulang.text.isEmpty || _ulang.text == _baru.text
      ? null
      : 'Kata sandi tidak sama.';

  bool get _siap =>
      _lama.text.isNotEmpty &&
      _baru.text.length >= _minPanjang &&
      _baru.text == _ulang.text;

  Future<void> _simpan() async {
    final nav = Navigator.of(context);
    final ok = await runAction(
      context,
      () => deps.auth.updatePassword(
        currentPassword: _lama.text,
        newPassword: _baru.text,
      ),
      done: 'Kata sandi diganti.',
    );
    if (ok) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text('Ubah kata sandi', style: AppText.h2),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LabeledField(
              label: 'Kata sandi saat ini',
              controller: _lama,
              obscure: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x12),
            LabeledField(
              label: 'Kata sandi baru',
              controller: _baru,
              obscure: true,
              errorText: _galatBaru,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x12),
            LabeledField(
              label: 'Ulangi kata sandi baru',
              controller: _ulang,
              obscure: true,
              errorText: _galatUlang,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _siap ? _simpan : null,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
